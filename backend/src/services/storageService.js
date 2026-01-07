const { S3Client, PutObjectCommand } = require('@aws-sdk/client-s3');
const { getSignedUrl } = require('@aws-sdk/s3-request-presigner');

const s3Client = new S3Client({
    region: process.env.AWS_REGION || 'us-east-1',
    credentials: {
        accessKeyId: process.env.AWS_ACCESS_KEY_ID,
        secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
    },
    forcePathStyle: true, // Try path style to see if it fixes 404
});

/**
 * Generate a pre-signed URL for uploading a file to S3
 * @param {string} fileName - Name of the file
 * @param {string} contentType - MIME type of the file
 * @returns {Promise<{uploadUrl: string, key: string}>}
 */
exports.getUploadPresignedUrl = async (fileName, contentType) => {
    try {
        const key = `uploads/${Date.now()}-${fileName}`;
        const command = new PutObjectCommand({
            Bucket: process.env.AWS_S3_BUCKET_NAME,
            Key: key,
            ContentType: contentType
        });

        console.log(`[S3] Generating URL for Bucket: ${process.env.AWS_S3_BUCKET_NAME}, Key: ${key}`);
        const uploadUrl = await getSignedUrl(s3Client, command, { expiresIn: 3600 });
        console.log(`[S3] Generated Upload URL: ${uploadUrl}`);

        return {
            uploadUrl,
            key,
            cdnUrl: `https://${process.env.AWS_S3_BUCKET_NAME}.s3.${process.env.AWS_REGION}.amazonaws.com/${key}`
        };
    } catch (error) {
        console.error('[S3] Error generating pre-signed URL:', error);
        throw new Error('Failed to generate upload URL');
    }
};
