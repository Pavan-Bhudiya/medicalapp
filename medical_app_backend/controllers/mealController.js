const Meal = require("../models/Meal");

const DEFAULT_GEMINI_MODELS = ["gemini-2.5-flash", "gemini-flash-latest"];

function getGeminiModels() {
  const fromEnv = process.env.GEMINI_MODEL;
  if (fromEnv) {
    return fromEnv
      .split(",")
      .map((model) => model.trim())
      .filter(Boolean);
  }
  return DEFAULT_GEMINI_MODELS;
}

function detectImageMimeType(base64) {
  try {
    const header = Buffer.from(base64.slice(0, 24), "base64");
    if (header[0] === 0x89 && header[1] === 0x50) return "image/png";
    if (header[0] === 0x47 && header[1] === 0x49) return "image/gif";
    if (header[0] === 0x52 && header[1] === 0x49) return "image/webp";
  } catch (_) {}
  return "image/jpeg";
}

function normalizeBase64Image(imageBase64) {
  const trimmed = imageBase64.trim();
  const dataUriMatch = trimmed.match(/^data:(image\/[a-zA-Z0-9.+-]+);base64,(.+)$/);
  if (dataUriMatch) {
    return { mimeType: dataUriMatch[1], data: dataUriMatch[2] };
  }
  return { mimeType: detectImageMimeType(trimmed), data: trimmed };
}

async function callGeminiVision(apiKey, imageBase64) {
  const { mimeType, data } = normalizeBase64Image(imageBase64);
  const apiVersion = process.env.GEMINI_API_VERSION || "v1beta";
  const models = getGeminiModels();
  let lastError = null;

  const requestBody = {
    contents: [
      {
        parts: [
          {
            text: "Analyze this meal image and return a JSON object with: 'foodName', 'carbsEstimate' (number in grams), 'calories' (number), 'estimatedGlucoseImpact' (number in mg/dL, approximate impact on blood sugar), and 'notes' (brief description). Only return the JSON.",
          },
          {
            inlineData: {
              mimeType,
              data,
            },
          },
        ],
      },
    ],
    generationConfig: {
      responseMimeType: "application/json",
    },
  };

  for (const model of models) {
    const url = `https://generativelanguage.googleapis.com/${apiVersion}/models/${model}:generateContent?key=${apiKey}`;
    const response = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(requestBody),
    });

    const result = await response.json();
    if (!result.error) {
      return { result, model };
    }

    lastError = result.error;
    console.error(`Gemini model ${model} failed:`, JSON.stringify(result.error, null, 2));

    // Only try the next model when this one is unavailable.
    if (result.error.code !== 404) {
      break;
    }
  }

  throw lastError || new Error("No Gemini models available");
}

const configuredGeminiModels = getGeminiModels();
const configuredGeminiVersion = process.env.GEMINI_API_VERSION || "v1beta";
console.log(
  `[Meals AI] Using Gemini API ${configuredGeminiVersion} with models: ${configuredGeminiModels.join(", ")}`,
);

exports.analyzeMeal = async (req, res) => {
  console.log("Analyze Meal called. Body size:", req.body?.imageBase64?.length);
  try {
    const { imageBase64 } = req.body;
    if (!imageBase64)
      return res.status(400).json({ message: "No image provided" });

    const API_KEY = process.env.GEMINI_API_KEY;
    if (!API_KEY)
      return res.status(500).json({ message: "AI API key not configured" });

    const { result: data, model } = await callGeminiVision(API_KEY, imageBase64);
    console.log("Gemini analysis succeeded with model:", model);

    if (
      !data.candidates ||
      data.candidates.length === 0 ||
      !data.candidates[0].content
    ) {
      console.error(
        "Unexpected Gemini Response format:",
        JSON.stringify(data, null, 2),
      );
      return res
        .status(500)
        .json({ message: "AI failed to generate a response" });
    }

    // Extract JSON from response text (fallback if model ignores responseMimeType)
    let text = data.candidates[0].content.parts[0].text;
    const jsonMatch = text.match(/\{[\s\S]*\}/);
    if (jsonMatch) {
      const result = JSON.parse(jsonMatch[0]);
      res.json(result);
    } else {
      console.error("Failed to find JSON in AI response text:", text);
      throw new Error("Failed to parse AI response content");
    }
  } catch (error) {
    console.error("AI Analysis Error:", error);
    const message =
      error?.message ||
      (typeof error === "string" ? error : "Failed to analyze meal");
    res.status(500).json({ message: `Failed to analyze meal: ${message}` });
  }
};

exports.addMeal = async (req, res) => {
  try {
    const {
      foodName,
      carbsEstimate,
      notes,
      mealType,
      imageUrl,
      calories,
      estimatedGlucoseImpact,
      autoUpdateGlucose,
    } = req.body;
    const meal = await Meal.create({
      userId: req.user.id,
      foodName,
      imageUrl,
      calories,
      carbsEstimate,
      notes,
      mealType,
    });

    if (autoUpdateGlucose && estimatedGlucoseImpact) {
      const Glucose = require("../models/Glucose");
      const { checkGlucose } = require("../services/alertService");

      const glucose = await Glucose.create({
        userId: req.user.id,
        level: estimatedGlucoseImpact,
        type: "after_meal",
        notes: `Auto-generated from meal: ${foodName}`,
      });

      // Trigger alert check in background
      checkGlucose(req.user.id, estimatedGlucoseImpact).catch((err) =>
        console.error("Alert check failed:", err),
      );
    }

    res.status(201).json(meal);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

exports.getUserMeals = async (req, res) => {
  try {
    // Patients can only see their own meals
    const targetUserId =
      req.user.role === "patient" ? req.user.id : req.params.userId;
    const meals = await Meal.find({ userId: targetUserId }).sort({
      createdAt: -1,
    });
    res.json(meals);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
