# multiprisma

> LLMs can't cause dumb errors anymore.

A dead-simple bash wrapper that serializes Prisma CLI executions using an exclusive file lock (`flock`). Prevents state corruption when multiple agents, terminals, or CI jobs try to run migrations simultaneously.

---

## The problem

When multiple processes run `prisma migrate dev` at the same time — whether from parallel Claude Code agents, multiple terminals, or concurrent CI steps — Prisma can:

- Create duplicate or conflicting migration files
- Enter a false "drift detected" state
- Corrupt the `_prisma_migrations` history table

`multiprisma` fixes this with a single primitive: **only one Prisma command runs at a time**.

---

## How it works

```bash
exec 200>/tmp/multiprisma.lock   # open a lock file on fd 200
flock -w 300 200                 # acquire exclusive lock (blocks up to 5 min)
npx prisma "$@"                  # run the actual command
# lock released automatically on exit
If a second instance is called while the first is running, it waits until the first finishes — then proceeds. No retries, no race conditions, no drama.

Usage
Drop multiprisma.sh into your project (e.g. scripts/multiprisma.sh) and add a script to package.json:


{
  "scripts": {
    "multiprisma": "bash scripts/multiprisma.sh"
  }
}
Then use it anywhere you'd use npx prisma:


# Instead of: npx prisma migrate dev --name add_users_table
npm run multiprisma -- migrate dev --name add_users_table

# Instead of: npx prisma migrate status
npm run multiprisma -- migrate status

# Instead of: npx prisma generate
npm run multiprisma -- generate

# Instead of: npx prisma studio
npm run multiprisma -- studio
If you get a permission error

chmod +x scripts/multiprisma.sh

```
### Requirements
Linux (uses flock from util-linux, available on all major distros)
Bash ≥ 4
npx in PATH
A package.json and prisma/ directory in the working directory
macOS: flock is not available by default. Install via brew install util-linux or use lockfile as an alternative.

### Configuration
Edit the constants at the top of multiprisma.sh:

### Variable	Default	Description
LOCK_FILE	/tmp/multiprisma.lock	Path to the lock file
LOCK_TIMEOUT	300	Seconds to wait before giving up
What it prevents
Scenario	Without multiprisma	With multiprisma
2 agents run migrate dev simultaneously	Duplicate migration files, drift errors	Second waits, then runs cleanly
CI + local dev overlap	Corrupted _prisma_migrations	Serialized, safe
Rapid sequential commands	Race condition on schema state	FIFO queue via lock
License
MIT


