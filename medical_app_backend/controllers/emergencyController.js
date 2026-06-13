const EmergencyContact = require("../models/EmergencyContact");

exports.getEmergencyContacts = async (req, res) => {
  try {
    const contacts = await EmergencyContact.find({ userId: req.user.id });
    res.json(contacts);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

exports.addEmergencyContact = async (req, res) => {
  try {
    const { name, phoneNumber, relationship, isPrimary } = req.body;

    if (!name || !phoneNumber) {
      return res
        .status(400)
        .json({ message: "Name and phone number are required" });
    }

    // Basic phone validation (at least 7 digits)
    if (phoneNumber.replace(/\D/g, "").length < 7) {
      return res.status(400).json({ message: "Invalid phone number format" });
    }

    // If this is set as primary, unset any existing primary contacts for this user
    if (isPrimary) {
      await EmergencyContact.updateMany(
        { userId: req.user.id, isPrimary: true },
        { isPrimary: false },
      );
    }

    const contact = await EmergencyContact.create({
      ...req.body,
      userId: req.user.id,
    });
    res.status(201).json(contact);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

exports.deleteEmergencyContact = async (req, res) => {
  try {
    await EmergencyContact.findOneAndDelete({
      _id: req.params.id,
      userId: req.user.id,
    });
    res.json({ message: "Deleted" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
