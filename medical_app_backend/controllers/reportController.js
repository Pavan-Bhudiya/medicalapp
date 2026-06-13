const Glucose = require('../models/Glucose');
const Meal = require('../models/Meal');
const MedicationLog = require('../models/MedicationLog');
const Activity = require('../models/Activity');
const PDFDocument = require('pdfkit');

// ── Helper: resolve date range ────────────────────────────────────────────────
const getDateRange = (range, query = {}) => {
  const end = new Date();
  let start = new Date();
  if (range === 'week') start.setDate(start.getDate() - 7);
  else if (range === 'month') start.setMonth(start.getMonth() - 1);
  else if (range === 'year') start.setFullYear(start.getFullYear() - 1);
  else if (range === 'custom' && query.start && query.end) {
    return { start: new Date(query.start), end: new Date(query.end) };
  }
  return { start, end };
};

// ── Helper: fetch report data (shared between JSON and PDF endpoints) ─────────
const fetchReportData = async (userId, range, query = {}) => {
  const { start, end } = getDateRange(range, query);

  const [glucoseData, meals, medLogs, activities, afterMealGlucose] =
    await Promise.all([
      Glucose.find({ userId, createdAt: { $gte: start, $lte: end } }),
      Meal.find({ userId, createdAt: { $gte: start, $lte: end } }),
      MedicationLog.find({ userId, takenAt: { $gte: start, $lte: end } }),
      Activity.find({ userId, createdAt: { $gte: start, $lte: end } }),
      Glucose.find({ userId, type: 'after_meal', createdAt: { $gte: start, $lte: end } }),
    ]);

  const levels = glucoseData.map(g => g.level);
  const avgGlucose = levels.length
    ? levels.reduce((a, b) => a + b, 0) / levels.length
    : 0;

  const avgCarbs = meals.length
    ? meals.reduce((a, b) => a + (b.carbsEstimate || 0), 0) / meals.length
    : 0;

  const totalDoses = medLogs.length;
  const takenOnTime = medLogs.filter(l => l.status === 'taken').length;
  const adherenceRate = totalDoses ? (takenOnTime / totalDoses) * 100 : 0;

  const totalCalories = activities.reduce((a, b) => a + (b.caloriesBurned || 0), 0);

  const avgAfterMeal = afterMealGlucose.length
    ? afterMealGlucose.reduce((a, b) => a + b.level, 0) / afterMealGlucose.length
    : 0;

  const mealTypes = meals.reduce((acc, m) => {
    acc[m.mealType] = (acc[m.mealType] || 0) + 1;
    return acc;
  }, {});

  return {
    period: { start, end },
    range,
    glucose: {
      avgGlucose: +avgGlucose.toFixed(1),
      lowCount: levels.filter(l => l < 70).length,
      highCount: levels.filter(l => l > 180).length,
      totalReadings: levels.length,
    },
    meals: { totalMeals: meals.length, avgCarbs: +avgCarbs.toFixed(1), mealTypes },
    medication: {
      totalDoses,
      takenOnTime,
      adherenceRate: adherenceRate.toFixed(1),
    },
    activity: { totalActivities: activities.length, totalCalories },
    correlation: { avgGlucoseAfterMeal: +avgAfterMeal.toFixed(1) },
  };
};

// ── Authorization helper ──────────────────────────────────────────────────────
const authorizeReport = async (req, userId) => {
  if (req.user.role === 'patient' && userId !== req.user.id) return false;
  if (req.user.role === 'doctor') {
    const DoctorPatient = require('../models/DoctorPatient');
    const ok = await DoctorPatient.exists({ doctorId: req.user.id, patientId: userId });
    if (!ok) return false;
  }
  return true;
};

// ── GET /api/reports/:userId  (JSON) ─────────────────────────────────────────
exports.getAdvancedReport = async (req, res) => {
  try {
    const { userId } = req.params;
    const { range = 'week' } = req.query;

    if (!(await authorizeReport(req, userId))) {
      return res.status(403).json({ message: 'Not authorized' });
    }

    const data = await fetchReportData(userId, range, req.query);
    res.json(data);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// ── GET /api/reports/:userId/pdf  (binary PDF) ───────────────────────────────
exports.downloadPdfReport = async (req, res) => {
  try {
    const { userId } = req.params;
    const { range = 'week' } = req.query;

    if (!(await authorizeReport(req, userId))) {
      return res.status(403).json({ message: 'Not authorized' });
    }

    const d = await fetchReportData(userId, range, req.query);
    const User = require('../models/User');
    const patient = await User.findById(userId).select('name email');

    const doc = new PDFDocument({ margin: 50 });
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader(
      'Content-Disposition',
      `attachment; filename="DiabeTrack_Report_${range}.pdf"`
    );
    doc.pipe(res);

    // Header
    doc
      .fontSize(22)
      .fillColor('#7F5AF0')
      .text('DiabeTrack Care — Health Report', { align: 'center' });
    doc.moveDown(0.5);
    doc
      .fontSize(11)
      .fillColor('#666666')
      .text(`Patient: ${patient?.name ?? userId}  |  Email: ${patient?.email ?? '—'}`, {
        align: 'center',
      });
    doc
      .fontSize(10)
      .text(
        `Period: ${new Date(d.period.start).toDateString()} → ${new Date(
          d.period.end
        ).toDateString()}  |  Range: ${range}`,
        { align: 'center' }
      );
    doc.moveDown();
    doc.moveTo(50, doc.y).lineTo(550, doc.y).strokeColor('#DDDDDD').stroke();
    doc.moveDown();

    // Glucose
    doc.fontSize(14).fillColor('#EF4444').text('Glucose');
    doc.fontSize(11).fillColor('#333333');
    doc.text(`  Average: ${d.glucose.avgGlucose} mg/dL`);
    doc.text(`  Total Readings: ${d.glucose.totalReadings}`);
    doc.text(`  Low Events (<70): ${d.glucose.lowCount}`);
    doc.text(`  High Events (>180): ${d.glucose.highCount}`);
    doc.text(`  Avg After-Meal Glucose: ${d.correlation.avgGlucoseAfterMeal} mg/dL`);
    doc.moveDown();

    // Medication
    doc.fontSize(14).fillColor('#A78BFA').text('Medication Adherence');
    doc.fontSize(11).fillColor('#333333');
    doc.text(`  Doses Taken: ${d.medication.takenOnTime} / ${d.medication.totalDoses}`);
    doc.text(`  Adherence Rate: ${d.medication.adherenceRate}%`);
    doc.moveDown();

    // Activity
    doc.fontSize(14).fillColor('#FB923C').text('Activity');
    doc.fontSize(11).fillColor('#333333');
    doc.text(`  Sessions: ${d.activity.totalActivities}`);
    doc.text(`  Calories Burned: ${d.activity.totalCalories} kcal`);
    doc.moveDown();

    // Meals
    doc.fontSize(14).fillColor('#22C55E').text('Meals');
    doc.fontSize(11).fillColor('#333333');
    doc.text(`  Total Meals Logged: ${d.meals.totalMeals}`);
    doc.text(`  Avg Carbs per Meal: ${d.meals.avgCarbs} g`);
    doc.moveDown();

    // Footer
    doc.moveDown(2);
    doc
      .fontSize(9)
      .fillColor('#999999')
      .text(
        `Generated by DiabeTrack Care on ${new Date().toDateString()}`,
        { align: 'center' }
      );

    doc.end();
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
