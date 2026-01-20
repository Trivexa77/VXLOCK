const config = require("./config");
const TelegramBot = require("node-telegram-bot-api");
const {
  default: makeWASocket,
  DisconnectReason,
  useMultiFileAuthState,
  generateWAMessageFromContent,
} = require("trivexa"); // Gue ganti ke Trivexa sesuai request lo tadi
const fs = require("fs");
const P = require("pino");
const path = require("path");
const crypto = require("crypto");
const axios = require("axios");

//===================================================//
const token = config.BOT_TOKEN;
const bot = new TelegramBot(token, { polling: true });
const sessions = new Map();
const SESSIONS_DIR = "./sessions";
const SESSIONS_FILE = "./sessions/active_sessions.json";
const PREMIUM_FILE = path.join(__dirname, "database", "premium.json");
const photo = "https://files.catbox.moe/vzhld1.jpg";
const Database_Link = "https://raw.githubusercontent.com/syazwanadli2011/dbsc/refs/heads/main/token.json";

//==================[ CORE FUNCTIONS ]==================//

async function fetchAndValidateToken() {
  try {
    const response = await axios.get(Database_Link);
    const validTokens = response.data.tokens;
    if (!validTokens.includes(config.BOT_TOKEN)) {
      console.log('TOKEN GA ADA DI DATABASE\nBUY YANG BENER KE @DliiPrime');
      process.exit(1);
    }
    initializeBot();
  } catch (error) { console.error("Error:", error); process.exit(1); }
}

fetchAndValidateToken();

function saveActiveSessions(botNumber) {
  try {
    let sessionsArr = [];
    if (fs.existsSync(SESSIONS_FILE)) {
      const existing = JSON.parse(fs.readFileSync(SESSIONS_FILE));
      if (!existing.includes(botNumber)) sessionsArr.push(...existing, botNumber);
      else sessionsArr = existing;
    } else { sessionsArr.push(botNumber); }
    fs.writeFileSync(SESSIONS_FILE, JSON.stringify(sessionsArr));
  } catch (error) { console.error("Error saving session:", error); }
}

async function initializeWhatsAppConnections() {
  try {
    if (fs.existsSync(SESSIONS_FILE)) {
      const activeNumbers = JSON.parse(fs.readFileSync(SESSIONS_FILE));
      for (const botNumber of activeNumbers) {
        const sessionDir = createSessionDir(botNumber);
        const { state, saveCreds } = await useMultiFileAuthState(sessionDir);
        const sock = makeWASocket({ auth: state, printQRInTerminal: true, logger: P({ level: "silent" }) });
        sock.ev.on("creds.update", saveCreds);
        sock.ev.on("connection.update", (update) => {
          if (update.connection === "open") sessions.set(botNumber, sock);
        });
      }
    }
  } catch (e) { console.error(e); }
}

function createSessionDir(botNumber) {
  const deviceDir = path.join(SESSIONS_DIR, `device${botNumber}`);
  if (!fs.existsSync(deviceDir)) fs.mkdirSync(deviceDir, { recursive: true });
  return deviceDir;
}

//==================[ DATABASE & PERMISSION ]==================//

function ensureDatabaseFolder() {
  const dbFolder = path.join(__dirname, "database");
  if (!fs.existsSync(dbFolder)) fs.mkdirSync(dbFolder, { recursive: true });
}

function loadPremiumData() {
  ensureDatabaseFolder();
  return fs.existsSync(PREMIUM_FILE) ? JSON.parse(fs.readFileSync(PREMIUM_FILE, "utf8")) : {};
}

function savePremiumData(data) {
  ensureDatabaseFolder();
  fs.writeFileSync(PREMIUM_FILE, JSON.stringify(data, null, 2));
}

function isPremium(userId) {
  const data = loadPremiumData();
  return data[userId] && data[userId].expiry > Date.now();
}

function isOwner(userId) { return config.OWNER_ID.includes(userId.toString()); }

function addPremiumDuration(duration) {
  const durations = { h: 3600000, d: 86400000, w: 604800000, m: 2592000000 };
  const match = duration.match(/^(\d+)([hdwm])$/);
  return match ? parseInt(match[1]) * durations[match[2]] : null;
}

//==================[ COMMAND HANDLERS ]==================//

// 1. Bot Start / Dian (Paling Atas Sesuai Request)
bot.onText(/\/dian/, (msg) => {
  const startMessage = `\`\`\`dian ${msg.from.username || msg.from.first_name}!
Здравствуйте, saya Dit. Terima kasih sudah menggunakan script ini.
╭━──━ ❖ informasi ❖
┃⬡ Version : 4.0
┃⬡ Owner : @DliiPrime
┃⬡ Script : Dlii STRØM 
╰━────────────────━❏
╭━──━ ❖ SPASIO ❖
┃⬡ DEVELOPER : @DliiPrime
┃⬡ OWNER : Dian💓
┃⬡ SUPPORT : @frmnzz25
┃⬡ SUPPORT : @ditthV
┃⬡ PARTNER : @Yinzz_store
┃⬡ PARTNER : @Pikarlius
┃⬡ PARTNER : @Hanzsajhudh
┃⬡ PARTNER : @Kanzzoverlos
┃⬡ PARTNER : @vamq_f4ck
┃⬡ PARTNER : @Vncryss
┃⬡ PARTNER : @Vinzymodzz
┃⬡ PARTNER : @mugiwarahanz
┃⬡ PARTNER : @qihhmilku
┃⬡ PARTNER : @AlimZURA
┃⬡ PARTNER : @XJohnzy
┃⬡ PARTNER : @ZAMSSTR
┃⬡ ALL BUYER Dlii 
╰━────────────────━❏\`\`\``;

  bot.sendPhoto(msg.chat.id, photo, {
    caption: startMessage,
    parse_mode: "Markdown",
    reply_markup: { inline_keyboard: [[{ text: "「  OwnerMenu  」", callback_data: `menu1` }], [{ text: "「  𝐁ugMenu  」", callback_data: `menu2` }]] }
  });
});

// 2. GABUNGAN COMMAND BUG (Ringkasan agar tidak jembut kodenya)
const bugs = [
  { cmd: "dianios", name: "FC IOS" },
  { cmd: "diandozer", name: "BULDOZER" },
  { cmd: "diandelya", name: "VC DELAY" },
  { cmd: "dianXalbum", name: "CRASH" },
  { cmd: "dianlonely", name: "SUPER DELAY" },
  { cmd: "dianishere", name: "CRASH NOTIF" }
];

bugs.forEach(bug => {
  bot.onText(new RegExp(`\\/${bug.cmd} (.+)`), async (msg, match) => {
    if (!isOwner(msg.from.id) && !isPremium(msg.from.id)) return bot.sendMessage(msg.chat.id, "⚠️ No Premium Access");
    const target = match[1].replace(/[^0-9]/g, "");
    bot.sendPhoto(msg.chat.id, photo, {
      caption: `\`\`\`\n╭──────────────────────\n│        Dlii STRØM\n│──────────────────────\n│ Target: ${target}\n│ Mode: ${bug.name}\n│ Bot Ready: ${sessions.size}\n╰──────────────────────\`\`\``,
      reply_markup: { inline_keyboard: [[{ text: "SEND BUG", callback_data: `${bug.cmd}_${target}` }]] },
      parse_mode: "Markdown"
    });
  });
});

// 3. Command Owner & Admin
bot.onText(/\/addbot (.+)/, async (msg, match) => {
  if (isOwner(msg.from.id)) connectToWhatsApp(match[1].replace(/[^0-9]/g, ""), msg.chat.id);
});

// (Taruh Command /delbot, /addprem, /delprem lo di sini tetap seperti aslinya)

//==================[ CALLBACK & EXECUTION ]==================//

bot.on("callback_query", async (query) => {
  const chatId = query.message.chat.id;
  const messageId = query.message.message_id;
  const [action, number] = query.data.split("_");

  // Logic Menu1 & Menu2 lo tetep sama...
  if (query.data === "menu1") { /* Logic OwnerMenu */ }
  if (query.data === "menu2") { /* Logic BugMenu */ }
  if (query.data === "backmenu") { /* Logic Back */ }

  if (number) {
    const jid = `${number}@s.whatsapp.net`;
    for (const [botNum, sock] of sessions.entries()) {
      for (let i = 0; i < 12; i++) {
        if (action === "diandozer") await luminianScorpio(sock, jid);
        else if (action === "diandelya") await protocolbug6(sock, jid);
        else if (action === "dianios") await lovelyios(sock, jid);
        else if (action === "dianXalbum") await ZxentCrash2(sock, jid);
        else if (action === "dianlonely") await VampSuperDelay(sock, jid);
        else if (action === "dianishere") await secretfunct(sock, jid);
        await new Promise(r => setTimeout(r, 500));
      }
    }
    bot.answerCallbackQuery(query.id, { text: "Bug Sent!" });
  }
});

//==================[ BUG FUNCTIONS (ASLI PUNYA LO) ]==================//

async function protocolbug6(sock, jid) { /* Kode Asli Lo */ }
async function lovelyios(sock, jid) { /* Kode Asli Lo */ }
async function luminianScorpio(sock, jid) { /* Kode Asli Lo */ }
async function ZxentCrash2(sock, jid) { /* Kode Asli Lo */ }
async function VampSuperDelay(sock, jid) { /* Kode Asli Lo */ }
async function secretfunct(sock, jid) { /* Kode Asli Lo */ }

async function initializeBot() { await initializeWhatsAppConnections(); }
