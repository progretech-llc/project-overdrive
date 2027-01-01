const slots = [1, 2, 3];
const bots = JSON.parse(document.getElementById("release")?.textContent || "null")?.roster.map(b=>b.id) ?? ["vanguard", "bulwark", "specter", "helios", "tempest", "titan"];

function checkSlot(slot) {
  if (!slots.includes(slot)) throw new RangeError("Expected slot 1, 2 or 3");
}

function validate(value) {
  if (!value || Object.getPrototypeOf(value) !== Object.prototype ||
      Reflect.ownKeys(value).length !== 7) throw new TypeError("Invalid save");
  const {version, slot, bot, paint, wins, round, crowns} = value;
  checkSlot(slot);
  if (version !== 1 || !bots.includes(bot) ||
      typeof paint !== "string" || !/^#[0-9a-f]{6}$/i.test(paint) ||
      !Number.isInteger(round) || round < 0 || round > 5 ||
      ![wins, crowns].every(n => Number.isInteger(n) && n >= 0 && n <= 2147483647))
    throw new TypeError("Invalid or unsupported save");
  return {version, slot, bot, paint, wins, round, crowns};
}

// Accidental corruption detection only. Keep reads synchronous inside IDB callbacks.
function checksum(data, updated) {
  let hash = 2166136261;
  for (const c of JSON.stringify([data, updated]))
    hash = Math.imul(hash ^ c.charCodeAt(0), 16777619);
  return hash >>> 0;
}

function snapshot(data, updated = Date.now()) {
  return {data, updated, checksum: checksum(data, updated)};
}

function decode(record, slot) {
  try {
    const data = validate(record.data);
    const {updated} = record;
    if ((slot === undefined || data.slot === slot) &&
        Number.isSafeInteger(updated) && updated > 0 &&
        record.checksum === checksum(data, updated)) return {...record, data};
  } catch {
    // A damaged snapshot must not hide its sibling.
  }
  return null;
}

function open() {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open("overdrive-public", 1);
    request.onupgradeneeded = () => request.result.createObjectStore("slots");
    request.onerror = () => reject(request.error);
    request.onsuccess = () => resolve(request.result);
  });
}

// Serialize reads with writes so recovery, migration and rotation cannot race.
async function access(slot, action, next) {
  checkSlot(slot);
  const db = await open();
  try {
    return await new Promise((resolve, reject) => {
      const tx = db.transaction("slots", "readwrite", {durability: "strict"});
      const store = tx.objectStore("slots");
      const request = store.get(slot);
      let result;
      tx.oncomplete = () => resolve(result);
      tx.onabort = () => reject(tx.error || new Error("Save interrupted"));
      request.onsuccess = () => {
        const row = request.result;
        let current = decode(row?.current, slot);
        let backup = decode(row?.backup, slot);
        let changed = false;
        if (!current && backup) {
          current = backup;
          backup = null;
          changed = true;
        } else if (!current && row?.version === 1) {
          // Migrate bare v1 game objects, retaining the original as a backup.
          try {
            const data = validate(row);
            if (data.slot === slot) {
              current = backup = snapshot(data);
              changed = true;
            }
          } catch { /* Leave invalid records untouched until a new save. */ }
        }
        if (action === "save" || (action === "restore" && backup)) {
          const data = next ?? backup.data;
          backup = current;
          current = snapshot(data);
          changed = true;
        }
        if (changed) store.put({current, backup}, slot);
        result = action === "list"
          ? {slot, data: current?.data ?? null, backup: !!backup, updated: current?.updated ?? 0}
          : current?.data ?? null;
      };
    });
  } finally {
    db.close();
  }
}

export async function load(slot) { return access(slot, "load"); }
export async function restore(slot) { return access(slot, "restore"); }
export async function list() { return Promise.all(slots.map(slot => access(slot, "list"))); }

export async function save(slot, data) {
  const clean = validate(data);
  if (clean.slot !== slot) throw new RangeError("Slot mismatch");
  return access(slot, "save", clean);
}

export async function exportFile(slot) {
  const data = await load(slot);
  if (!data) throw new Error("Empty slot");
  return new Blob([JSON.stringify({format: "overdrive-1", ...snapshot(data)})],
    {type: "application/json"});
}

export async function importFile(slot, file) {
  checkSlot(slot);
  if (!(file instanceof Blob) || file.size > 4096) throw new TypeError("Invalid save file");
  const record = JSON.parse(await file.text());
  const valid = decode(record);
  if (!valid || record.format !== "overdrive-1" || Object.keys(record).length !== 4)
    throw new TypeError("Damaged or unsupported save file");
  return save(slot, {...valid.data, slot});
}
