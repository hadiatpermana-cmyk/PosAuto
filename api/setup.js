// POST /api/setup  -> jalankan schema.sql, buat toko pertama + akun admin.
// Connection string & service role key HANYA dipakai di request ini, tidak disimpan.
const { Client } = require('pg');
const { createClient } = require('@supabase/supabase-js');

module.exports = async (req, res) => {
  if (req.method !== 'POST') return res.status(405).json({ error: 'Gunakan POST' });

  const { dbUrl, projectUrl, serviceKey, namaToko, namaAdmin, email, password } = req.body || {};
  if (![dbUrl, projectUrl, serviceKey, namaToko, namaAdmin, email, password].every(Boolean))
    return res.status(400).json({ error: 'Semua kolom wajib diisi.' });
  if (String(password).length < 6) return res.status(400).json({ error: 'Password minimal 6 karakter.' });

  const db = new Client({ connectionString: dbUrl, ssl: { rejectUnauthorized: false } });
  try {
    await db.connect();

    // Kunci: tolak jika database ini sudah pernah disetup
    const cek = await db.query(`select to_regclass('public.app_meta') as t`);
    if (cek.rows[0].t) {
      const done = await db.query(`select 1 from public.app_meta where key = 'setup_done' and value = 'true'`);
      if (done.rowCount) return res.status(409).json({ error: 'Database ini sudah pernah disetup.' });
    }

    // 1. Schema
    const sql = require('./_schema');
    await db.query('begin');
    await db.query(sql);

    // 2. Toko pertama
    const toko = await db.query(`insert into public.toko (nama_toko) values ($1) returning id`, [namaToko]);
    const tokoId = toko.rows[0].id;
    await db.query('commit');

    // 3. Akun admin (email langsung terkonfirmasi)
    const admin = createClient(projectUrl, serviceKey, { auth: { persistSession: false } });
    const { data, error } = await admin.auth.admin.createUser({
      email, password, email_confirm: true,
      user_metadata: { nama_lengkap: namaAdmin, toko_id: tokoId },
    });
    if (error) throw new Error('Gagal membuat akun admin: ' + error.message);

    await db.query(`update public.profiles set role = 'admin', toko_id = $2, nama_lengkap = $3 where id = $1`,
      [data.user.id, tokoId, namaAdmin]);

    // 4. Tandai selesai
    await db.query(`insert into public.app_meta (key, value) values ('setup_done','true')
                    on conflict (key) do update set value = 'true'`);

    return res.status(200).json({ ok: true, tokoId });
  } catch (e) {
    try { await db.query('rollback'); } catch (_) {}
    return res.status(500).json({ error: e.message });
  } finally {
    try { await db.end(); } catch (_) {}
  }
};
