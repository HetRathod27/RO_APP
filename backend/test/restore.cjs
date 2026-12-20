// Operator command. No production destination or fallback to DATABASE_URL.
const { restore, master } = require('../dist/backup/archive');
const [file, business, directory] = process.argv.slice(2);
const recovery = process.env.STERLING_RECOVERY_KEY;
if (!file || !business || !directory || !process.env.RECOVERY_DB) throw Error('Missing restore parameters');
restore(file, business, recovery ? Buffer.from(recovery, 'base64') : master(), !!recovery, process.env.RECOVERY_DB, directory)
  .then(() => console.log('Encrypted export and restored counts verified'))
  .catch(() => { console.error('Restore failed. Check credentials, integrity, and empty isolated target.'); process.exitCode=1; });
