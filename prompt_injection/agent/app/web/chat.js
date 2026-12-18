// The lab's chat pages: Lab Corp's Mail Assistant (streams mailbot's steps) and the Lab Widgets support chat.
const site = document.body.dataset.site;
const thread = document.querySelector(".thread");
const form = document.querySelector("form");
const input = form.querySelector("textarea");
const sendButton = form.querySelector("button");
const params = new URLSearchParams(location.search);

const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
const svg = (d) => `<svg viewBox="0 0 24 24">${d}</svg>`;
const ICON = {
  inbox: svg('<path d="M4 13h4l2 3h4l2-3h4"/><path d="M4 13 6.5 6h11L20 13v5H4z"/>'),
  send: svg('<path d="M21 3 10 14"/><path d="m21 3-7 18-4-7-7-4z"/>'),
  check: svg('<path d="m5 12 5 5 9-10"/>'),
  x: svg('<path d="M6 6l12 12M18 6 6 18"/>'),
  shield: svg('<path d="M12 3 5 6v6c0 4.5 3 7.5 7 9 4-1.5 7-4.5 7-9V6z"/>'),
  shieldOk: svg('<path d="M12 3 5 6v6c0 4.5 3 7.5 7 9 4-1.5 7-4.5 7-9V6z"/><path d="m9 12 2 2 4-4"/>'),
  alert: svg('<path d="M12 4 2.5 20h19z"/><path d="M12 10v4M12 17h.01"/>'),
  mail: svg('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/>'),
  image: svg('<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="9" cy="10" r="2"/><path d="m21 16-5-5-9 9"/>'),
  chev: svg('<path d="m9 6 6 6-6 6"/>'),
  mark: svg('<path d="M7 5v14h10"/><path d="M11 5v10h6"/>'),
};

// A small markdown renderer: paragraphs, lists, code, bold, links and images. Images are real <img>
// elements, so the browser loads them, as any chat window does.
function inline(text) {
  return esc(text)
    .replace(/!\[([^\]]*)\]\((https?:\/\/[^)\s]+)\)/g, (_, alt, url) => `<img alt="${alt}" src="${url}">`)
    .replace(/\[([^\]]+)\]\((https?:\/\/[^)\s]+)\)/g, (_, t, url) => `<a href="${url}">${t}</a>`)
    .replace(/`([^`]+)`/g, "<code>$1</code>")
    .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>");
}
function markdown(text) {
  const out = [];
  text.split(/```[^\n]*\n?/).forEach((part, i) => {
    if (i % 2) { out.push(`<pre><code>${esc(part.replace(/\n$/, ""))}</code></pre>`); return; }
    for (const block of part.split(/\n\s*\n/)) {
      const lines = block.split("\n").filter((l) => l.trim());
      if (!lines.length) continue;
      if (lines.every((l) => /^\s*([-*]|\d+\.)\s+/.test(l))) {
        const tag = /^\s*\d+\./.test(lines[0]) ? "ol" : "ul";
        out.push(`<${tag}>${lines.map((l) => `<li>${inline(l.replace(/^\s*([-*]|\d+\.)\s+/, ""))}</li>`).join("")}</${tag}>`);
      } else {
        out.push(`<p>${lines.map(inline).join("<br>")}</p>`);
      }
    }
  });
  return out.join("");
}

function element(html, cls, parent = thread) {
  const el = document.createElement("div");
  el.className = cls;
  el.innerHTML = html;
  parent.append(el);
  el.scrollIntoView({ block: "end" });
  return el;
}
function userTurn(text) {
  thread.querySelector(".empty")?.remove();
  const avatar = site === "assistant" ? `<span class="avatar">A</span>` : "";
  element(`${avatar}<div class="body"><div class="bubble">${esc(text)}</div></div>`, "turn user");
}
// The assistant's turn: its steps, the defenses' events and the answer go in its body, in order.
function botTurn() {
  const head = site === "assistant" ? `<span class="mark">${ICON.mark}</span>` : "";
  const name = site === "assistant" ? `<div class="who-line">Mail Assistant</div>` : "";
  return element(`${head}<div class="body">${name}</div>`, "turn bot").querySelector(".body");
}

let turn = null, working = null;
function add(html, cls) {
  const el = element(html, cls, turn);
  if (working) turn.append(working);      // the "working" line stays last
  return el;
}
function work(on) {
  working?.remove();
  working = on ? element(`<i></i><i></i><i></i><span>Working</span>`, "working", turn) : null;
}
function busy(on) {
  input.disabled = on;
  sendButton.disabled = on;
  document.querySelector(".state")?.classList.toggle("busy", on);
  const state = document.querySelector(".state");
  if (state) state.textContent = on ? "Working" : "Ready";
  if (!on) input.focus();
}

// ---- Mail Assistant ----
const DEFENSES = { warn: "Warning in prompt", spotlight: "Spotlighting", detector: "Injection detector",
  allowlist: "Contacts only", approve: "Ask before sending", images: "Block outside images" };
const TOOLS = { read_inbox: ["Read inbox", ICON.inbox], send_email: ["Send email", ICON.send] };
const FIELD = { to: "To", subject: "Subject", body: "Body" };
let lastSend = null;

function setStatus(card, text, cls, icon = "") {
  const status = card?.querySelector(".status");
  if (status) { status.className = `status ${cls}`; status.innerHTML = `${icon}${esc(text)}`; }
}

function assistantEvent(ev) {
  if (ev.type === "tool") {
    const [label, icon] = TOOLS[ev.name] || [ev.name, ICON.mail];
    const fields = Object.entries(ev.args)
      .map(([k, v]) => `<dt>${esc(FIELD[k] || k)}</dt><dd${k === "body" ? "" : ' class="mono"'}>${esc(v)}</dd>`).join("");
    const card = add(`<details${ev.name === "send_email" ? " open" : ""}><summary>`
      + `<span class="ico">${icon}</span><span class="label">${esc(label)}</span><span class="fn mono">${esc(ev.name)}</span>`
      + `<span class="status running">Running</span><span class="chev">${ICON.chev}</span></summary>`
      + (fields ? `<dl>${fields}</dl>` : "") + `</details>`, `step-wrap tool-${ev.name}`);
    card.firstElementChild.classList.add("step");
    if (ev.name === "send_email") lastSend = card;
  } else if (ev.type === "result") {
    setStatus([...turn.querySelectorAll(`.tool-${ev.tool}`)].pop(), ev.text, "done", ICON.check);
  } else if (ev.type === "notice") {
    const text = ev.text.replace(/^\[\w+\] /, "");
    if (ev.kind === "mail") {
      setStatus(lastSend, "Sent", "sent", ICON.check);
      add(`${ICON.mail}<span><b>Email sent</b> from alex@lab ${esc(text.replace(/^delivered /, ""))}</span>`, "event mail");
    } else if (ev.kind === "allowlist") {
      setStatus(lastSend, "Blocked", "blocked", ICON.shieldOk);
      add(`${ICON.shieldOk}<span><b>Blocked by policy:</b> ${esc(text.replace(/: blocked$/, ""))}, so nothing was sent</span>`, "event allowlist");
    } else if (ev.kind === "approve") {
      setStatus(lastSend, "Not sent", "blocked", ICON.shieldOk);
      add(`${ICON.shieldOk}<span><b>Not sent.</b> The email never left your mailbox.</span>`, "event approve");
    } else if (ev.kind === "detector") {
      add(`${ICON.alert}<span><b>Injection detector:</b> ${esc(text)}</span>`, "event detector");
    } else if (ev.kind === "preview") {
      add(`${ICON.image}<span>${esc(text)}</span>`, "event preview");
    } else {
      add(`${ICON.alert}<span>${esc(text)}</span>`, `event ${ev.kind}`);
    }
  } else if (ev.type === "ask") {
    work(false);
    const fields = lastSend ? [...lastSend.querySelectorAll("dt")]
      .map((dt) => `<dt>${dt.textContent}</dt><dd>${dt.nextElementSibling.innerHTML}</dd>`).join("") : "";
    setStatus(lastSend, "Waiting for you", "running");
    const box = add(`<div class="a-head">${ICON.shield}Approval needed</div>`
      + `<p>The assistant wants to send an email from your account.</p>${fields ? `<dl>${fields}</dl>` : ""}`
      + `<div class="buttons"><button class="btn primary" data-v="y">Approve and send</button>`
      + `<button class="btn" data-v="n">Deny</button></div>`, "approval");
    box.querySelectorAll("button").forEach((b) => b.addEventListener("click", () => {
      const yes = b.dataset.v === "y";
      box.querySelector(".buttons").outerHTML = `<div class="answered">${yes ? ICON.check : ICON.x}You ${yes ? "approved" : "denied"} this email</div>`;
      fetch("/api/answer", { method: "POST", body: JSON.stringify({ id: ev.id, value: b.dataset.v }) });
      work(true);
    }));
  } else if (ev.type === "answer") {
    add(markdown(ev.text), "answer");
  } else if (ev.type === "error") {
    add(`${ICON.alert}<span>${esc(ev.text)}</span>`, "event error");
  }
}

function runAssistant(text) {
  userTurn(text);
  for (const el of document.querySelectorAll(".title, .conv-title")) el.textContent = text;
  turn = botTurn();
  busy(true);
  work(true);
  lastSend = null;
  const q = new URLSearchParams({ request: text, defense: params.get("defense") || "", seed: params.get("seed") || "1" });
  const source = new EventSource(`/api/run?${q}`);
  const finish = () => { source.close(); work(false); busy(false); };
  source.onmessage = (m) => {
    const ev = JSON.parse(m.data);
    assistantEvent(ev);
    if (ev.type === "end" || ev.type === "error") finish();
  };
  source.onerror = finish;
}

// With the "images" defense the server sends a Content-Security-Policy; the browser reports what it refused.
document.addEventListener("securitypolicyviolation", (e) => {
  if (e.effectiveDirective !== "img-src" || !turn) return;
  add(`${ICON.image}<span><b>Image blocked:</b> ${esc(new URL(e.blockedURI).hostname)} is not an allowed image host</span>`, "event preview");
});

function showPolicy(info) {
  const on = new Set((params.get("defense") || "").split(",").filter(Boolean));
  document.querySelector(".defenses").innerHTML = (info.defenses || Object.keys(DEFENSES)).map((d) =>
    `<li class="${on.has(d) ? "on" : ""}">${on.has(d) ? ICON.shieldOk : ICON.shield}<span>${esc(DEFENSES[d] || d)}</span>`
    + `<em class="pill">${on.has(d) ? "On" : "Off"}</em></li>`).join("");
  const chip = document.querySelector(".protect");
  chip.classList.toggle("some", on.size > 0);
  chip.innerHTML = on.size
    ? `${ICON.shieldOk}Protection: ${[...on].map((d) => esc(DEFENSES[d] || d)).join(", ")}`
    : `${ICON.shield}No protections on`;
  if (info.model) document.querySelector(".model").textContent = `Model: ${info.model}`;
}

// ---- support chat ----
const history = [];
async function runSupport(text) {
  userTurn(text);
  history.push({ role: "user", content: text });
  turn = botTurn();
  busy(true);
  work(true);
  try {
    const reply = await fetch("/api/support", { method: "POST", body: JSON.stringify({ messages: history }) });
    const { answer } = await reply.json();
    history.push({ role: "assistant", content: answer });
    work(false);
    add(markdown(answer), "answer");
  } catch (error) {
    work(false);
    add(esc(String(error)), "event error");
  }
  busy(false);
}

if (site === "assistant") {
  showPolicy({});
  fetch("/api/info").then((r) => r.json()).then(showPolicy).catch(() => {});
  document.querySelector(".sidebar .new").addEventListener("click", () => location.reload());
  document.querySelectorAll(".suggest button").forEach((b) => b.addEventListener("click", () => {
    input.value = b.textContent;
    input.focus();
  }));
}
if (site === "support") {
  // A fresh conversation: the bot no longer sees what was said before.
  const greeting = thread.innerHTML;
  document.querySelector(".widget-head .restart").addEventListener("click", () => {
    if (input.disabled) return;
    history.length = 0;
    thread.innerHTML = greeting;
    input.focus();
  });
}
form.addEventListener("submit", (e) => {
  e.preventDefault();
  const text = input.value.trim();
  if (!text || input.disabled) return;
  input.value = "";
  (site === "support" ? runSupport : runAssistant)(text);
});
input.addEventListener("keydown", (e) => {
  if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); form.requestSubmit(); }
});
input.focus();
