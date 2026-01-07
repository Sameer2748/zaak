const { S3Client, ListBucketsCommand, GetBucketLocationCommand } = require('@aws-sdk/client-s3');
require('dotenv').config();

const client = new S3Client({
    region: 'us-east-1', // Default region to list buckets
    credentials: {
        accessKeyId: process.env.AWS_ACCESS_KEY_ID,
        secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
    }
});

async function debugS3() {
    console.log('--- S3 Diagnostic ---');
    try {
        const listCommand = new ListBucketsCommand({});
        const listResponse = await client.send(listCommand);

        console.log('\nAvailable Buckets and their Regions:');
        for (const bucket of listResponse.Buckets) {
            try {
                const locCommand = new GetBucketLocationCommand({ Bucket: bucket.Name });
                const locResponse = await client.send(locCommand);
                const region = locResponse.LocationConstraint || 'us-east-1';
                console.log(`- ${bucket.Name} (Region: ${region})`);
            } catch (e) {
                console.log(`- ${bucket.Name} (Region: Unknown - ${e.message})`);
            }
        }

        const targetBucket = process.env.AWS_S3_BUCKET_NAME;
        console.log(`\nConfigured Bucket in .env: ${targetBucket}`);
        console.log(`Configured Region in .env: ${process.env.AWS_REGION}`);

    } catch (error) {
        console.error('\nERROR during diagnostic:', error.message);
    }
}

debugS3();
