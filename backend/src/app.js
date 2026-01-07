const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const dotenv = require('dotenv');
const errorHandler = require('./middleware/errorHandler');

dotenv.config();

const app = express();

// Middleware
app.use(cors());
app.use(express.json());
app.use(morgan('dev'));

// Routes
app.get('/', (req, res) => {
    res.json({ message: 'Welcome to ZAAK API' });
});

// Auth routes
app.use('/api/auth', require('./routes/auth.routes'));
// User routes
// app.use('/api/users', require('./routes/user.routes'));
// Restaurant routes
app.use('/api/restaurants', require('./routes/restaurant.routes'));
// Post routes
app.use('/api/posts', require('./routes/post.routes'));
// Upload routes
app.use('/api/upload', require('./routes/upload.routes'));

// Error Handler
app.use(errorHandler);

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
    console.log(`Server is running on port ${PORT}`);
});

module.exports = app;
