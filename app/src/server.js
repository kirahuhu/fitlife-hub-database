const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const express = require('express');
const { sqlErrorMiddleware } = require('./utils/sqlError');
const healthRoutes = require('./routes/health.routes');
const membersRoutes = require('./routes/members.routes');
const checkinRoutes = require('./routes/checkin.routes');
const invoicesRoutes = require('./routes/invoices.routes');
const ptRoutes = require('./routes/pt.routes');
const staffRoutes = require('./routes/staff.routes');
const statsRoutes = require('./routes/stats.routes');
const perfRoutes = require('./routes/perf.routes');

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(express.json());
app.use(express.static(path.join(__dirname, '..', 'public')));

app.use('/api/health', healthRoutes);
app.use('/api/members', membersRoutes);
app.use('/api/checkin', checkinRoutes);
app.use('/api/invoices', invoicesRoutes);
app.use('/api/pt', ptRoutes);
app.use('/api/staff', staffRoutes);
app.use('/api/stats', statsRoutes);
app.use('/api/perf', perfRoutes);

app.use('/api', (_req, res) => {
  res.status(404).json({
    ok: false,
    error: { type: 'NOT_FOUND', message: 'Endpoint API không tồn tại.' },
  });
});

app.use(sqlErrorMiddleware);

app.listen(PORT, () => {
  console.log(`FitLife Hub Web dang chay tai http://localhost:${PORT}`);
});
