const twilio = require('twilio');

const accountSid = process.env.TWILIO_ACCOUNT_SID;
const authToken = process.env.TWILIO_AUTH_TOKEN;
const phoneNumber = process.env.TWILIO_PHONE_NUMBER;

let client;

if (accountSid && authToken) {
    client = twilio(accountSid, authToken);
    console.log('[Twilio] Service initialized successfully.');
} else {
    console.warn('[Twilio] Missing credentials. Service will run in MOCK mode.');
    if (!accountSid) console.warn(' - Missing TWILIO_ACCOUNT_SID');
    if (!authToken) console.warn(' - Missing TWILIO_AUTH_TOKEN');
    if (!phoneNumber) console.warn(' - Missing TWILIO_PHONE_NUMBER');
}

/**
 * Send an OTP via SMS
 * @param {string} to - Destination phone number
 * @param {string} otp - The OTP to send
 */
exports.sendSmsOtp = async (to, otp) => {
    try {
        // Normalize phone number to E.164 (+91 for India if missing)
        let formattedTo = to.trim();
        if (!formattedTo.startsWith('+')) {
            // Default to India (+91) if no country code provided
            formattedTo = formattedTo.length === 10 ? `+91${formattedTo}` : `+${formattedTo}`;
        }

        if (!client) {
            console.log(`[Twilio Mock] Sending OTP ${otp} to ${formattedTo}`);
            return true;
        }

        const message = await client.messages.create({
            body: `Your ZAAK verification code is: ${otp}`,
            from: phoneNumber,
            to: formattedTo
        });

        console.log(`[Twilio] SMS sent for ${formattedTo}: ${message.sid}`);
        return true;
    } catch (error) {
        console.error('[Twilio] Error sending SMS:', error);
        throw new Error('Failed to send SMS OTP');
    }
};
