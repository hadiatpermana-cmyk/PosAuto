// Opsional: bila SUPABASE_URL & SUPABASE_ANON_KEY diisi di Environment Variables Vercel,
// semua perangkat (termasuk karyawan) otomatis memakai database yang sama.
module.exports = (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  res.status(200).json({ url: process.env.SUPABASE_URL || '', key: process.env.SUPABASE_ANON_KEY || '' });
};
