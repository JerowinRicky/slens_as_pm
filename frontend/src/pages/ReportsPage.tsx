import { useEffect, useState, useRef } from 'react';
import {
  Box, Typography, Card, CardContent, Button,
  FormControl, InputLabel, Select, MenuItem, TextField,
  Table, TableBody, TableCell, TableContainer, TableHead, TableRow,
  Chip, CircularProgress, Snackbar, Grid,
} from '@mui/material';
import { Assessment, Download, PlayArrow, Refresh } from '@mui/icons-material';
import { getReports, requestReport, getErrorMessage, type ReportExport } from '../services/empApi';
import { TableRowsSkeleton, FormFieldSkeleton } from '../components/Skeletons';

const REPORT_TYPES = [
  { value: 'ApplicationUsage', label: 'Application Usage Report' },
  { value: 'BrowserUsage', label: 'Browser Activity Report' },
];

const FORMATS = [
  { value: 'PDF', label: 'Adobe PDF (.pdf)' },
  { value: 'Excel', label: 'Microsoft Excel (.xlsx)' },
  { value: 'CSV', label: 'Comma Separated Values (.csv)' },
];

const STATUS_STYLE: Record<string, { color: string; bg: string }> = {
  Completed:  { color: '#10B981', bg: 'rgba(16,185,129,0.08)' },
  Processing: { color: '#F59E0B', bg: 'rgba(245,158,11,0.08)' },
  Failed:     { color: '#EF4444', bg: 'rgba(239,68,68,0.08)' },
  Pending:    { color: '#2563EB', bg: '#EFF6FF' },
};

export default function ReportsPage() {
  const [reports, setReports] = useState<ReportExport[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [exportType, setExportType] = useState('ApplicationUsage');
  const [format, setFormat] = useState('PDF');
  const [startDate, setStartDate] = useState(
    new Date(Date.now() - 7 * 24 * 3600 * 1000).toISOString().split('T')[0]
  );
  const [endDate, setEndDate] = useState(new Date().toISOString().split('T')[0]);
  const [generating, setGenerating] = useState(false);
  const [snack, setSnack] = useState('');
  const pollTimerRef = useRef<any | null>(null);

  const fetchReports = (isRefresh = false) => {
    if (isRefresh) {
      setRefreshing(true);
    } else {
      setLoading(true);
    }
    getReports()
      .then((r) => setReports(r.data))
      .catch((err) => {
        console.error(err);
        setSnack(getErrorMessage(err));
      })
      .finally(() => {
        setLoading(false);
        setRefreshing(false);
      });
  };

  useEffect(() => {
    fetchReports();
    return () => {
      if (pollTimerRef.current) clearInterval(pollTimerRef.current);
    };
  }, []);

  // Production-grade auto-polling for pending/processing background reports
  useEffect(() => {
    const hasPending = reports.some(r => r.status === 'Pending' || r.status === 'Processing');
    if (hasPending) {
      if (!pollTimerRef.current) {
        pollTimerRef.current = setInterval(() => {
          getReports()
            .then(r => setReports(r.data))
            .catch(() => {});
        }, 3000);
      }
    } else {
      if (pollTimerRef.current) {
        clearInterval(pollTimerRef.current);
        pollTimerRef.current = null;
      }
    }
  }, [reports]);

  const handleGenerate = async () => {
    setGenerating(true);
    try {
      const payload = {
        report_type: exportType,
        format,
        start_date: new Date(startDate).toISOString(),
        end_date: new Date(endDate + 'T23:59:59.999Z').toISOString(),
      };
      await requestReport(payload);
      setSnack('Export request dispatched successfully.');
      fetchReports(true);
    } catch (err) {
      console.error(err);
      setSnack(getErrorMessage(err));
    } finally {
      setGenerating(false);
    }
  };

  const BASE_URL = import.meta.env.VITE_API_URL || 'http://localhost:8000';

  return (
    <Box sx={{ p: 0.5 }}>
      <Typography variant="h6" sx={{ mb: 2, fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A' }}>
        Export Reports & Analytics
      </Typography>

      <Grid container spacing={2}>
        {/* Request New Report */}
        <Grid size={{ xs: 12, md: 4 }}>
          <Card>
            <CardContent sx={{ p: 2 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 2 }}>
                <Box sx={{
                  width: 28, height: 28, borderRadius: 1.5, bgcolor: '#EFF6FF',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                }}>
                  <Assessment sx={{ color: '#2563EB', fontSize: 16 }} />
                </Box>
                <Typography variant="subtitle1" sx={{ fontWeight: 600, color: '#0F172A' }}>Request Export</Typography>
              </Box>

              {loading ? (
                <>
                  <FormFieldSkeleton />
                  <FormFieldSkeleton />
                  <FormFieldSkeleton />
                  <FormFieldSkeleton />
                  <FormFieldSkeleton height={34} sx={{ mb: 0 }} />
                </>
              ) : (
                <>
                  <FormControl fullWidth sx={{ mb: 2 }} size="small">
                    <InputLabel>Report Type</InputLabel>
                    <Select value={exportType} label="Report Type" onChange={(e) => setExportType(e.target.value)}>
                      {REPORT_TYPES.map((t) => <MenuItem key={t.value} value={t.value} sx={{ fontSize: '0.75rem' }}>{t.label}</MenuItem>)}
                    </Select>
                  </FormControl>

                  <FormControl fullWidth sx={{ mb: 2 }} size="small">
                    <InputLabel>Export Format</InputLabel>
                    <Select value={format} label="Export Format" onChange={(e) => setFormat(e.target.value)}>
                      {FORMATS.map((f) => <MenuItem key={f.value} value={f.value} sx={{ fontSize: '0.75rem' }}>{f.label}</MenuItem>)}
                    </Select>
                  </FormControl>

                  <TextField
                    label="Start Date"
                    type="date"
                    fullWidth
                    size="small"
                    value={startDate}
                    onChange={(e) => setStartDate(e.target.value)}
                    slotProps={{ inputLabel: { shrink: true } }}
                    sx={{ mb: 2 }}
                  />
                  <TextField
                    label="End Date"
                    type="date"
                    fullWidth
                    size="small"
                    value={endDate}
                    onChange={(e) => setEndDate(e.target.value)}
                    slotProps={{ inputLabel: { shrink: true } }}
                    sx={{ mb: 2 }}
                  />

                  <Button
                    variant="contained"
                    fullWidth
                    size="small"
                    startIcon={generating ? <CircularProgress size={14} color="inherit" /> : <PlayArrow />}
                    onClick={handleGenerate}
                    disabled={generating}
                    sx={{ height: 34, borderRadius: 1, fontWeight: 700 }}
                  >
                    {generating ? 'Requesting...' : 'Run Async Report'}
                  </Button>
                </>
              )}
            </CardContent>
          </Card>
        </Grid>

        {/* Report History */}
        <Grid size={{ xs: 12, md: 8 }}>
          <Card>
            <CardContent sx={{ p: 0 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', p: 2, pb: 1.5 }}>
                <Typography variant="subtitle2" sx={{ fontWeight: 600, color: '#0F172A' }}>Export History</Typography>
                <Button
                  startIcon={refreshing ? <CircularProgress size={14} color="inherit" /> : <Refresh />}
                  onClick={() => fetchReports(true)}
                  disabled={refreshing}
                  size="small"
                  variant="outlined"
                  sx={{ py: 0.25, fontSize: '0.7rem' }}
                >
                  Refresh
                </Button>
              </Box>
              <TableContainer>
                <Table size="small">
                  <TableHead>
                    <TableRow>
                      <TableCell>Requested Date</TableCell>
                      <TableCell>Report Type</TableCell>
                      <TableCell>Format</TableCell>
                      <TableCell>Status</TableCell>
                      <TableCell align="right">Download</TableCell>
                    </TableRow>
                  </TableHead>
                  <TableBody>
                    {loading ? (
                      <TableRowsSkeleton columns={5} rows={6} />
                    ) : reports.length === 0 ? (
                      <TableRow>
                        <TableCell colSpan={5} align="center" sx={{ py: 4 }}>
                          <Typography color="text.secondary" sx={{ fontSize: '0.75rem' }}>No reports generated yet.</Typography>
                        </TableCell>
                      </TableRow>
                    ) : (
                      reports.map((r) => {
                        const st = STATUS_STYLE[r.status] ?? { color: '#475569', bg: 'rgba(71,85,105,0.06)' };
                        return (
                          <TableRow key={r.id} hover sx={{ '&:hover': { bgcolor: '#F8FAFC' } }}>
                            <TableCell>
                              <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.65rem' }}>
                                {new Date(r.created_at).toLocaleString()}
                              </Typography>
                            </TableCell>
                            <TableCell>
                              <Typography variant="body2" sx={{ fontWeight: 600, fontSize: '0.72rem' }}>
                                {r.type === 'ApplicationUsage' ? 'App Logs' : 'Browser Activity'}
                              </Typography>
                              <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.62rem' }}>ID: {r.id.slice(0, 8)}…</Typography>
                            </TableCell>
                            <TableCell>
                              <Chip label={r.format} size="small" variant="outlined"
                                sx={{ borderColor: '#E2E8F0', color: 'text.secondary', fontSize: '0.65rem', height: 18 }} />
                            </TableCell>
                            <TableCell>
                              <Chip
                                label={r.status}
                                size="small"
                                sx={{ bgcolor: st.bg, color: st.color, fontWeight: 700, fontSize: '0.65rem', height: 18, border: `1px solid ${st.color}25` }}
                              />
                            </TableCell>
                            <TableCell align="right">
                              {r.status === 'Completed' && r.download ? (
                                <Button
                                  component="a"
                                  href={`${BASE_URL}${r.download}`}
                                  target="_blank"
                                  size="small"
                                  startIcon={<Download sx={{ fontSize: '0.9rem' }} />}
                                  variant="text"
                                  sx={{ py: 0.25, fontSize: '0.7rem' }}
                                >
                                  Download
                                </Button>
                              ) : (
                                <Typography variant="caption" color="text.secondary">—</Typography>
                              )}
                            </TableCell>
                          </TableRow>
                        );
                      })
                    )}
                  </TableBody>
                </Table>
              </TableContainer>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      <Snackbar open={!!snack} autoHideDuration={4000} onClose={() => setSnack('')} message={snack} />
    </Box>
  );
}