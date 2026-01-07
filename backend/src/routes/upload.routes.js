const express = require('express');
const router = express.Router();
const storageService = require('../services/storageService');
const { protect } = require('../middleware/auth');

router.get('/presigned-url', protect, async (req, res, next) => {
    try {
        const { fileName, contentType } = req.query;
        if (!fileName || !contentType) {
            return res.status(400).json({ message: 'fileName and contentType are required' });
        }

        const data = await storageService.getUploadPresignedUrl(fileName, contentType);
        res.status(200).json({
            success: true,
            ...data
        });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
