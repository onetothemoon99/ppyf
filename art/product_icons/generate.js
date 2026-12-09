// ไอคอนพาส/สินค้าเกมใหม่ (universe 10781483581) สร้าง 2026-12-06 แทนโลโก้ชั่วคราว 30 อัน
// สไตล์เดียวกับไอคอนเดิม (การ์ดมุมมน พื้นสีพาสเทล ภาพกลาง ป้ายชื่อด้านล่าง) · ของขวัญ = มีกล่องของขวัญมุมขวาบน
// ใช้: node art/product_icons/generate.js  (ONLY=<file> วาดอันเดียว) → png/<file>.png + preview.png
// ตาราง ITEMS: file, id (ID ใหม่), kind (pass/product), art, label, bg, gift

const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");

const OUT = __dirname;
const CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe";
const INK = "#3b2a20";
const THAI = "'Leelawadee UI','Tahoma',sans-serif";

// ---------- ชิ้นส่วนพื้นฐาน ----------
function sparkle(x, y, r, fill = "#fff") {
	return `<path d="M${x},${y - r} Q${x + r * 0.14},${y - r * 0.14} ${x + r},${y} Q${x + r * 0.14},${y + r * 0.14} ${x},${y + r} Q${x - r * 0.14},${y + r * 0.14} ${x - r},${y} Q${x - r * 0.14},${y - r * 0.14} ${x},${y - r}Z" fill="${fill}"/>`;
}
function heart(cx, cy, r, fill, sw = 8) {
	return `<path transform="translate(${cx} ${cy}) scale(${r / 20})" d="M0,18 C-30,-4 -20,-24 -8,-22 C-3,-21 0,-16 0,-13 C0,-16 3,-21 8,-22 C20,-24 30,-4 0,18Z"
		fill="${fill}" stroke="${INK}" stroke-width="${(sw * 20) / r}" stroke-linejoin="round"/>`;
}
function bolt(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})"><path d="M8,-70 L-34,6 H-4 L-16,70 L34,-14 H4 Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/></g>`;
}
function coin(x, y, r) {
	return `<g><ellipse cx="${x}" cy="${y + r * 0.18}" rx="${r}" ry="${r * 0.92}" fill="#c98a12" stroke="${INK}" stroke-width="7"/>
		<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${r * 0.92}" fill="url(#gold)" stroke="${INK}" stroke-width="7"/>
		<ellipse cx="${x}" cy="${y}" rx="${r * 0.62}" ry="${r * 0.56}" fill="none" stroke="#c98a12" stroke-width="5"/>
		${sparkle(x, y, r * 0.38, "#fff6c4")}</g>`;
}
function eyes(x1, x2, y, r = 9) {
	return `<circle cx="${x1}" cy="${y}" r="${r}" fill="${INK}"/><circle cx="${x2}" cy="${y}" r="${r}" fill="${INK}"/>
		<circle cx="${x1 + r * 0.35}" cy="${y - r * 0.4}" r="${r * 0.38}" fill="#fff"/><circle cx="${x2 + r * 0.35}" cy="${y - r * 0.4}" r="${r * 0.38}" fill="#fff"/>`;
}
function blush(x, y, r = 11) {
	return `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${r * 0.6}" fill="#ff8fb1" opacity="0.8"/>`;
}

// ปลาหันขวา
function fish(x, y, scale, deg, c) {
	return `<g transform="translate(${x} ${y}) rotate(${deg}) scale(${scale})">
		<path d="M-96,0 L-178,-62 Q-146,0 -178,62Z" fill="${c.fin}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-40,-58 Q0,-122 58,-62Z" fill="${c.fin}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-122,0 C-66,-82 72,-84 136,0 C72,84 -66,82 -122,0Z" fill="${c.body}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-96,20 C-40,62 62,62 118,18 C60,36 -40,38 -96,20Z" fill="${c.belly}"/>
		<path d="M48,-44 Q24,0 48,44" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>
		<circle cx="84" cy="-14" r="20" fill="#fff" stroke="${INK}" stroke-width="7"/>
		<circle cx="90" cy="-13" r="10" fill="${INK}"/><circle cx="94" cy="-18" r="4" fill="#fff"/>
		<path d="M114,20 Q124,24 130,14" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round"/>
	</g>`;
}

// ไก่อ้วนกลม หันขวา จุดกลางลำตัว x,y
function chicken(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})">
		<path d="M-78,-10 L-112,-46 L-96,-4 L-120,-14 L-90,22Z" fill="#fff" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M-6,74 L-14,100 M14,74 L18,100" stroke="#f29a2e" stroke-width="10" stroke-linecap="round"/>
		<ellipse cx="0" cy="10" rx="88" ry="74" fill="#fff" stroke="${INK}" stroke-width="9"/>
		<path d="M18,-92 Q24,-118 40,-104 Q52,-124 62,-100 Q80,-106 72,-82Z" fill="#ff4d5e" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<circle cx="44" cy="-48" r="48" fill="#fff" stroke="${INK}" stroke-width="9"/>
		<path d="M-50,20 Q-20,60 22,26 Q-6,8 -50,20Z" fill="#f3ece0" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		${eyes(36, 66, -56, 8)}
		<path d="M84,-46 L112,-36 L84,-26Z" fill="#ffb02e" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>
		<path d="M80,-22 Q90,-6 78,4 Q70,-8 80,-22Z" fill="#ff4d5e" stroke="${INK}" stroke-width="5"/>
		${blush(28, -34, 9)}
	</g>`;
}

// ชามอาหารสีชมพู
function bowl(x, y, s = 1, fill = "#ff8fb8") {
	let grains = "";
	for (let i = 0; i < 9; i++) grains += `<ellipse cx="${-64 + i * 16}" cy="${-14 - (i % 2) * 10}" rx="13" ry="10" fill="#f7d774" stroke="${INK}" stroke-width="4"/>`;
	return `<g transform="translate(${x} ${y}) scale(${s})">${grains}
		<path d="M-96,-12 H96 Q92,58 0,62 Q-92,58 -96,-12Z" fill="${fill}" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M-70,8 Q-60,40 -20,46" fill="none" stroke="#ffffff99" stroke-width="9" stroke-linecap="round"/>
		<circle cx="30" cy="22" r="13" fill="#fff"/><circle cx="16" cy="6" r="5" fill="#fff"/><circle cx="30" cy="2" r="5" fill="#fff"/><circle cx="44" cy="6" r="5" fill="#fff"/>
	</g>`;
}

// นาฬิกา
function clock(x, y, r) {
	return `<g><circle cx="${x}" cy="${y}" r="${r}" fill="#fff" stroke="${INK}" stroke-width="9"/>
		<circle cx="${x}" cy="${y}" r="${r * 0.82}" fill="none" stroke="#6fd6f7" stroke-width="8"/>
		<path d="M${x},${y} V${y - r * 0.58} M${x},${y} L${x + r * 0.42},${y + r * 0.2}" stroke="${INK}" stroke-width="9" stroke-linecap="round"/>
		<circle cx="${x}" cy="${y}" r="7" fill="${INK}"/></g>`;
}
function fastArrows(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})" fill="#4db8ff" stroke="${INK}" stroke-width="7" stroke-linejoin="round">
		<path d="M-40,-30 L0,0 L-40,30Z"/><path d="M0,-30 L40,0 L0,30Z"/></g>`;
}

// เบ็ด ไม้เฉียงจากซ้ายล่างไปขวาบน + สายห้อยเครื่องราง
function rod(fill, charm) {
	return `<path d="M120,404 L372,108" stroke="${INK}" stroke-width="26" stroke-linecap="round"/>
		<path d="M120,404 L372,108" stroke="${fill}" stroke-width="12" stroke-linecap="round"/>
		<path d="M120,404 L162,355" stroke="#5a3a24" stroke-width="16" stroke-linecap="round"/>
		<circle cx="190" cy="330" r="26" fill="#d9d9e6" stroke="${INK}" stroke-width="8"/><circle cx="190" cy="330" r="8" fill="${INK}"/>
		<path d="M372,108 Q384,190 360,236" fill="none" stroke="#ffffffcc" stroke-width="4"/>
		<path d="M372,108 Q384,190 360,236" fill="none" stroke="${INK}" stroke-width="2" stroke-dasharray="1 0"/>
		${charm}`;
}
function butterfly(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})">
		<path d="M0,0 C-30,-70 -96,-60 -78,-10 C-70,10 -30,10 0,0Z" fill="#b57cff" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M0,0 C30,-70 96,-60 78,-10 C70,10 30,10 0,0Z" fill="#b57cff" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M0,4 C-20,14 -62,30 -50,56 C-36,70 -10,40 0,4Z" fill="#ff8fd8" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M0,4 C20,14 62,30 50,56 C36,70 10,40 0,4Z" fill="#ff8fd8" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<circle cx="-46" cy="-24" r="10" fill="#fff6c4"/><circle cx="46" cy="-24" r="10" fill="#fff6c4"/>
		<ellipse cx="0" cy="8" rx="9" ry="34" fill="${INK}"/>
		<path d="M-3,-22 Q-14,-44 -24,-48 M3,-22 Q14,-44 24,-48" stroke="${INK}" stroke-width="5" fill="none" stroke-linecap="round"/>
	</g>`;
}
function bee(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})">
		<ellipse cx="-14" cy="-40" rx="26" ry="36" transform="rotate(-24 -14 -40)" fill="#e6f7ff" stroke="${INK}" stroke-width="6"/>
		<ellipse cx="18" cy="-40" rx="26" ry="36" transform="rotate(24 18 -40)" fill="#e6f7ff" stroke="${INK}" stroke-width="6"/>
		<ellipse cx="0" cy="6" rx="56" ry="42" fill="#ffd23f" stroke="${INK}" stroke-width="8"/>
		<path d="M-20,-34 Q-26,6 -20,46 M14,-38 Q8,6 14,46" stroke="${INK}" stroke-width="14" fill="none"/>
		<path d="M-56,6 L-74,6" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>
		${eyes(34, 50, -2, 6)}${blush(44, 14, 7)}
	</g>`;
}

// ---------- ภาพกลางแต่ละแบบ ----------
const ART = {
	fish40: () => `
		<path d="M110,330 Q180,300 256,330 Q332,300 402,330 L402,392 Q332,362 256,392 Q180,362 110,392Z" fill="#fff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M256,330 V392" stroke="${INK}" stroke-width="7"/>
		<path d="M130,350 Q190,330 240,350 M272,350 Q322,330 382,350 M130,370 Q190,350 240,370 M272,370 Q322,350 382,370" stroke="#9ad0ff" stroke-width="6" fill="none" stroke-linecap="round"/>
		${fish(236, 214, 0.78, -12, { body: "#4db8ff", belly: "#c9ecff", fin: "#2a93d6" })}
		<circle cx="380" cy="150" r="58" fill="url(#gold)" stroke="${INK}" stroke-width="9"/>
		<text x="380" y="172" text-anchor="middle" font-family="'Arial Black',sans-serif" font-size="58" fill="${INK}">40</text>`,
	boombox: () => `
		<path d="M176,150 Q176,100 256,100 Q336,100 336,150" fill="none" stroke="${INK}" stroke-width="18" stroke-linecap="round"/>
		<rect x="96" y="146" width="320" height="200" rx="34" fill="#ff6fa8" stroke="${INK}" stroke-width="10"/>
		<rect x="190" y="168" width="132" height="40" rx="10" fill="#6fd6f7" stroke="${INK}" stroke-width="7"/>
		<circle cx="170" cy="274" r="52" fill="#3b2a50" stroke="${INK}" stroke-width="8"/><circle cx="170" cy="274" r="22" fill="#b57cff"/>
		<circle cx="342" cy="274" r="52" fill="#3b2a50" stroke="${INK}" stroke-width="8"/><circle cx="342" cy="274" r="22" fill="#b57cff"/>
		<path d="M110,170 Q130,160 150,168" stroke="#ffffffaa" stroke-width="8" fill="none" stroke-linecap="round"/>
		<g fill="${INK}"><ellipse cx="420" cy="118" rx="14" ry="11"/><path d="M430,118 V70 L452,78" stroke="${INK}" stroke-width="7" fill="none"/>
		<ellipse cx="96" cy="104" rx="12" ry="9"/><path d="M104,104 V64" stroke="${INK}" stroke-width="6"/></g>`,
	llama: () => `
		<path d="M190,330 V390 M232,336 V392 M300,336 V392 M338,330 V390" stroke="${INK}" stroke-width="26" stroke-linecap="round"/>
		<path d="M190,330 V390 M232,336 V392 M300,336 V392 M338,330 V390" stroke="#fff" stroke-width="12" stroke-linecap="round"/>
		<path d="M160,300 C150,240 200,226 260,234 C330,226 380,244 372,300 C370,346 170,350 160,300Z" fill="#fff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M220,240 Q270,226 320,240 L316,300 Q270,312 224,300Z" fill="#b57cff" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M232,262 H308 M232,282 H308" stroke="#ffe94f" stroke-width="7"/>
		<path d="M150,262 C130,200 136,150 150,120 L196,124 C190,170 196,220 212,250Z" fill="#fff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<ellipse cx="170" cy="118" rx="52" ry="42" fill="#fff" stroke="${INK}" stroke-width="9"/>
		<path d="M140,86 L132,40 L158,78 M190,80 L204,38 L206,84" fill="#fff" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		${eyes(152, 186, 112, 8)}${blush(140, 132, 9)}${blush(198, 132, 9)}
		<path d="M162,140 Q170,148 178,140" fill="none" stroke="${INK}" stroke-width="5" stroke-linecap="round"/>
		<path d="M372,280 Q404,262 396,234" fill="none" stroke="${INK}" stroke-width="14" stroke-linecap="round"/>
		${sparkle(372, 148, 22, "#ffe94f")}${sparkle(410, 200, 14, "#ff8fd8")}${sparkle(300, 176, 12, "#6fd6f7")}`,
	chickenAuto: () => `${chicken(220, 214, 1.15)}${bowl(330, 350, 0.95)}`,
	donate: () => `
		${heart(236, 220, 128, "#ff5f8f", 11)}
		<path d="M168,162 Q184,140 210,142" stroke="#ffffffaa" stroke-width="12" fill="none" stroke-linecap="round"/>
		${coin(350, 336, 46)}${coin(296, 362, 40)}${coin(388, 270, 34)}`,
	luck: () => `
		<path d="M256,150 V396" stroke="${INK}" stroke-width="26" stroke-linecap="round"/><path d="M256,150 V396" stroke="#a0662f" stroke-width="12" stroke-linecap="round"/>
		<path d="M150,236 H362" stroke="${INK}" stroke-width="24" stroke-linecap="round"/><path d="M150,236 H362" stroke="#a0662f" stroke-width="10" stroke-linecap="round"/>
		<path d="M196,220 H316 L330,340 Q256,360 182,340Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M150,236 L136,256 M150,236 L132,236 M362,236 L378,256 M362,236 L380,236" stroke="#f7d774" stroke-width="8" stroke-linecap="round"/>
		<circle cx="256" cy="166" r="50" fill="#ffe7a8" stroke="${INK}" stroke-width="9"/>
		${eyes(238, 274, 166, 8)}${blush(226, 184, 8)}${blush(286, 184, 8)}
		<path d="M246,190 Q256,198 266,190" fill="none" stroke="${INK}" stroke-width="5" stroke-linecap="round"/>
		<path d="M172,132 Q256,96 340,132 Q256,146 172,132Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M216,128 Q220,76 256,74 Q292,76 296,128Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M218,116 H294" stroke="#ff5f8f" stroke-width="10"/>
		${sparkle(150, 150, 22)}${sparkle(368, 320, 18)}${sparkle(372, 120, 14, "#fff6c4")}`,
	rodButterfly: () => rod("#7b5cff", `<path d="M372,108 Q380,170 362,214" fill="none" stroke="${INK}" stroke-width="3"/>${butterfly(352, 262, 0.82)}`),
	rodBee: () => rod("#ffb02e", `<path d="M372,108 Q380,170 362,214" fill="none" stroke="${INK}" stroke-width="3"/>${bee(358, 262, 0.95)}`),
	fox: () => {
		let tails = "";
		for (let i = 0; i < 9; i++) {
			const deg = -96 + i * 24;
			tails += `<g transform="translate(256 330) rotate(${deg})"><path d="M0,0 C-40,-80 -34,-200 0,-236 C34,-200 40,-80 0,0Z" fill="#ff9a3c" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
				<path d="M0,-236 C-16,-214 -18,-186 0,-170 C18,-186 16,-214 0,-236Z" fill="#fff"/></g>`;
		}
		return `${tails}
			<path d="M188,220 L176,128 L236,182Z M324,220 L336,128 L276,182Z" fill="#ff9a3c" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<path d="M196,196 L188,150 L222,182Z M316,196 L324,150 L290,182Z" fill="#ffd0e0"/>
			<path d="M170,236 C170,180 342,180 342,236 C342,300 300,332 256,346 C212,332 170,300 170,236Z" fill="#ff9a3c" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<path d="M196,270 C220,272 240,290 256,346 C272,290 292,272 316,270 C310,312 280,336 256,346 C232,336 202,312 196,270Z" fill="#fff"/>
			${eyes(224, 288, 244, 10)}${blush(206, 270, 10)}${blush(306, 270, 10)}
			<ellipse cx="256" cy="300" rx="12" ry="8" fill="${INK}"/>`;
	},
	ghost: () => `
		<path d="M156,380 V230 C156,150 356,150 356,230 V380 L322,354 L290,384 L256,354 L222,384 L190,354Z" fill="#fff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M184,228 Q190,190 220,182" stroke="#e6f0ff" stroke-width="14" fill="none" stroke-linecap="round"/>
		${eyes(222, 290, 250, 13)}${blush(206, 284, 12)}${blush(306, 284, 12)}
		<path d="M244,288 Q256,302 268,288" fill="none" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>
		<path d="M176,170 Q256,130 336,170 Q256,184 176,170Z" fill="#f2c45a" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M214,164 Q218,110 256,108 Q294,110 298,164Z" fill="#f2c45a" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M216,152 H296" stroke="#ff7a3c" stroke-width="10"/>
		<path d="M146,214 L120,238 M146,214 L118,212 M366,214 L392,238 M366,214 L394,212" stroke="#f2c45a" stroke-width="8" stroke-linecap="round"/>
		${sparkle(110, 140, 18, "#b57cff")}${sparkle(404, 312, 16, "#b57cff")}`,
	broomCat: () => `
		<path d="M96,330 L412,210" stroke="${INK}" stroke-width="24" stroke-linecap="round"/><path d="M96,330 L412,210" stroke="#a0662f" stroke-width="11" stroke-linecap="round"/>
		<path d="M380,222 L452,154 L470,214 L462,262Z" fill="#f2c45a" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M396,220 L452,182 M404,232 L462,226" stroke="#c98a3a" stroke-width="6" stroke-linecap="round"/>
		<path d="M374,214 L396,238" stroke="#b57cff" stroke-width="16" stroke-linecap="round"/>
		<path d="M196,270 C186,210 296,196 300,254 Z" fill="#3b3350" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M196,262 Q160,250 150,212" fill="none" stroke="${INK}" stroke-width="22" stroke-linecap="round"/><path d="M196,262 Q160,250 150,212" fill="none" stroke="#3b3350" stroke-width="10" stroke-linecap="round"/>
		<circle cx="264" cy="190" r="50" fill="#3b3350" stroke="${INK}" stroke-width="9"/>
		<path d="M226,164 L222,124 L252,148Z M302,164 L306,124 L276,148Z" fill="#3b3350" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<ellipse cx="246" cy="190" rx="12" ry="14" fill="#ffe94f"/><ellipse cx="284" cy="190" rx="12" ry="14" fill="#ffe94f"/>
		<ellipse cx="248" cy="192" rx="5" ry="10" fill="${INK}"/><ellipse cx="286" cy="192" rx="5" ry="10" fill="${INK}"/>
		${blush(234, 214, 8)}${blush(296, 214, 8)}
		<path d="M258,214 L264,220 L270,214" fill="none" stroke="#ff8fb1" stroke-width="5" stroke-linecap="round"/>
		<path d="M210,148 Q264,124 320,148 Q264,160 210,148Z" fill="#7b5cff" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M236,146 L266,52 L290,146Z" fill="#7b5cff" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M240,134 H288" stroke="#ffe94f" stroke-width="9"/>
		${sparkle(120, 170, 18)}${sparkle(380, 110, 16, "#ffe94f")}${sparkle(160, 380, 14)}`,
	chickenInstant: () => `
		<path d="M170,236 C170,150 342,150 342,236 L322,252 L298,230 L270,256 L244,230 L216,256 L190,232Z" fill="#fff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<circle cx="256" cy="226" r="54" fill="#ffe94f" stroke="${INK}" stroke-width="9"/>
		${eyes(238, 274, 216, 8)}<path d="M248,234 L256,246 L264,234Z" fill="#ffb02e" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
		<path d="M164,262 L190,240 L216,264 L244,238 L270,264 L298,238 L322,262 L348,244 C356,330 316,384 256,384 C196,384 156,330 164,262Z" fill="#fff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M190,300 Q196,340 222,358" stroke="#ece4d6" stroke-width="12" fill="none" stroke-linecap="round"/>
		${bolt(384, 168, 1.1)}${sparkle(126, 170, 20)}${sparkle(392, 330, 16)}`,
	chickenSpeed: () => `${chicken(200, 250, 1.05)}${clock(362, 168, 64)}${fastArrows(370, 300, 1)}`,
	growInstant: () => {
		const m = (x, y, d) => `<g transform="translate(${x} ${y}) rotate(${d})"><path d="M0,-26 C20,-28 28,-4 22,12 C16,30 -4,32 -16,24 C-28,14 -24,-24 0,-26Z" fill="url(#mango)" stroke="${INK}" stroke-width="6"/></g>`;
		return `<path d="M236,392 L244,270 H268 L276,392Z" fill="#a0662f" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<path d="M120,392 H392" stroke="#6fd05a" stroke-width="20" stroke-linecap="round"/>
			<path d="M256,92 C330,88 372,140 366,196 C392,232 360,290 300,282 C280,300 232,300 212,282 C150,290 120,232 146,196 C140,140 182,88 256,92Z" fill="#58c04e" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
			<path d="M186,150 Q206,122 240,118" stroke="#8fe07f" stroke-width="12" fill="none" stroke-linecap="round"/>
			${m(200, 220, -10)}${m(300, 180, 12)}${m(262, 250, -4)}${m(320, 244, 20)}
			${bolt(110, 170, 0.9)}${sparkle(410, 120, 18)}${sparkle(400, 330, 14)}`;
	},
};

// ---------- กล่องของขวัญมุมขวาบน ----------
function giftBox() {
	return `<g transform="translate(398 86) rotate(10)">
		<rect x="-50" y="-22" width="100" height="78" rx="10" fill="#ff5f8f" stroke="${INK}" stroke-width="8"/>
		<rect x="-58" y="-42" width="116" height="30" rx="8" fill="#ff7aa8" stroke="${INK}" stroke-width="8"/>
		<rect x="-11" y="-42" width="22" height="98" fill="#ffe94f" stroke="${INK}" stroke-width="6"/>
		<path d="M0,-42 C-34,-80 -60,-50 -30,-42Z M0,-42 C34,-80 60,-50 30,-42Z" fill="#ffe94f" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>
	</g>`;
}

// ---------- การ์ด ----------
const BG = {
	blue: ["#e6f6ff", "#8fd3ff", "#2a93d6"],
	pink: ["#fff0f6", "#ffb3d1", "#d94f8a"],
	purple: ["#f4ecff", "#c9a8ff", "#6b3fc9"],
	gold: ["#fffbe0", "#ffd75a", "#c98a12"],
	green: ["#efffe8", "#a6e690", "#3f9a3c"],
	orange: ["#fff3e6", "#ffc58f", "#d9732a"],
	night: ["#e9e4ff", "#9d8cff", "#3b2a80"],
	teal: ["#e6fffa", "#86e6d2", "#1f9a86"],
};

function cardSvg(it) {
	const [light, mid, dark] = BG[it.bg];
	let rays = "";
	for (let i = 0; i < 16; i++) {
		const a1 = (i * 2 * Math.PI) / 16, a2 = a1 + Math.PI / 32;
		rays += `<path d="M256,236 L${256 + 520 * Math.cos(a1)},${236 + 520 * Math.sin(a1)} L${256 + 520 * Math.cos(a2)},${236 + 520 * Math.sin(a2)}Z"/>`;
	}
	const label = it.label;
	const fs_ = label.length > 12 ? 34 : label.length > 9 ? 38 : 42;
	return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
	<defs>
		<radialGradient id="bg" cx="50%" cy="42%" r="70%"><stop offset="0" stop-color="${light}"/><stop offset="1" stop-color="${mid}"/></radialGradient>
		<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff3a8"/><stop offset="0.5" stop-color="#ffc62e"/><stop offset="1" stop-color="#e0940f"/></linearGradient>
		<linearGradient id="mango" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffe066"/><stop offset="1" stop-color="#ff9f1c"/></linearGradient>
		<clipPath id="card"><rect x="0" y="0" width="512" height="512" rx="92"/></clipPath>
	</defs>
	<g clip-path="url(#card)">
		<rect width="512" height="512" fill="url(#bg)"/>
		<g fill="#ffffff" opacity="0.28">${rays}</g>
		${sparkle(70, 80, 18)}${sparkle(452, 420, 14)}${sparkle(60, 300, 10)}
	</g>
	<rect x="7" y="7" width="498" height="498" rx="86" fill="none" stroke="#ffffff" stroke-width="10" opacity="0.7"/>
	<g>${ART[it.art]()}</g>
	${it.gift ? giftBox() : ""}
	<rect x="${256 - 150}" y="420" width="300" height="70" rx="35" fill="#fff" stroke="${dark}" stroke-width="8"/>
	<text x="256" y="${470 - (42 - fs_) / 2}" text-anchor="middle" font-family="${THAI}" font-weight="700" font-size="${fs_}" fill="${dark}">${label}</text>
	</svg>`;
}

// ---------- รายการ (ID ใหม่จาก MIGRATION_10781483581.md) ----------
const ITEMS = [
	{ file: "pass_fish40", id: 2108373042, kind: "pass", art: "fish40", label: "สะสมปลา 40", bg: "blue" },
	{ file: "pass_boombox", id: 2109523950, kind: "pass", art: "boombox", label: "BOOMBOX", bg: "purple" },
	{ file: "pass_llama", id: 2111480935, kind: "pass", art: "llama", label: "ลามะวิเศษ", bg: "purple" },
	{ file: "pass_chicken_auto", id: 2108684906, kind: "pass", art: "chickenAuto", label: "AUTO", bg: "orange" },
	...[[10, 3740587479], [30, 3740587728], [50, 3740587742], [100, 3740587757], [300, 3740587770], [500, 3740587811], [1000, 3740587819]].map(([n, id]) => (
		{ file: "donate_" + n, id, kind: "product", art: "donate", label: "บริจาค " + n, bg: "pink" })),
	{ file: "luck_x100", id: 3740587831, kind: "product", art: "luck", label: "x100", bg: "gold" },
	{ file: "luck_x100_gift", id: 3740587840, kind: "product", art: "luck", label: "x100", bg: "gold", gift: true },
	{ file: "rod_butterfly", id: 3740587888, kind: "product", art: "rodButterfly", label: "เบ็ดผีเสื้อ", bg: "purple" },
	{ file: "rod_butterfly_gift", id: 3740587896, kind: "product", art: "rodButterfly", label: "เบ็ดผีเสื้อ", bg: "purple", gift: true },
	{ file: "rod_bee", id: 3740587899, kind: "product", art: "rodBee", label: "เบ็ดผึ้งน้อย", bg: "gold" },
	{ file: "rod_bee_gift", id: 3740587932, kind: "product", art: "rodBee", label: "เบ็ดผึ้งน้อย", bg: "gold", gift: true },
	{ file: "boombox_gift", id: 3740588109, kind: "product", art: "boombox", label: "Music Box", bg: "purple", gift: true },
	{ file: "fox", id: 3740588148, kind: "product", art: "fox", label: "จิ้งจอก 9 หาง", bg: "orange" },
	{ file: "fox_gift", id: 3740588178, kind: "product", art: "fox", label: "จิ้งจอก 9 หาง", bg: "orange", gift: true },
	{ file: "ghost", id: 3740588196, kind: "product", art: "ghost", label: "ผีน้อยปักหุ่น", bg: "night" },
	{ file: "ghost_gift", id: 3740588206, kind: "product", art: "ghost", label: "ผีน้อยปักหุ่น", bg: "night", gift: true },
	{ file: "llama_gift", id: 3740588210, kind: "product", art: "llama", label: "ลามะวิเศษ", bg: "purple", gift: true },
	{ file: "broom_cat", id: 3740588244, kind: "product", art: "broomCat", label: "ไม้กวาดแมวแม่มด", bg: "night" },
	{ file: "broom_cat_gift", id: 3740588259, kind: "product", art: "broomCat", label: "ไม้กวาดแมวแม่มด", bg: "night", gift: true },
	{ file: "chicken_instant", id: 3740588272, kind: "product", art: "chickenInstant", label: "เสร็จทันที", bg: "teal" },
	{ file: "chicken_speed", id: 3740588288, kind: "product", art: "chickenSpeed", label: "เร่งเวลาไก่", bg: "teal" },
	{ file: "chicken_auto_gift", id: 3740588332, kind: "product", art: "chickenAuto", label: "AUTO", bg: "orange", gift: true },
	{ file: "chicken_instant_gift", id: 3740588338, kind: "product", art: "chickenInstant", label: "เสร็จทันที", bg: "teal", gift: true },
	{ file: "orchard_grow", id: 3740588345, kind: "product", art: "growInstant", label: "โตทันที", bg: "green" },
];
module.exports = { ITEMS };

function shot(htmlPath, pngPath, w, h) {
	execFileSync(CHROME, [
		"--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
		`--window-size=${w},${h}`, `--screenshot=${pngPath}`, "file:///" + htmlPath.replace(/\\/g, "/"),
	], { stdio: "ignore" });
}

if (require.main === module) {
	fs.mkdirSync(path.join(OUT, "png"), { recursive: true });
	const tmp = path.join(OUT, "_render.html");
	const ONLY = process.env.ONLY;
	for (const it of ONLY ? ITEMS.filter((x) => x.file === ONLY) : ITEMS) {
		fs.writeFileSync(tmp, `<!doctype html><html><head><meta charset="utf-8"></head><body style="margin:0;overflow:hidden;background:transparent">${cardSvg(it)}</body></html>`);
		shot(tmp, path.join(OUT, "png", it.file + ".png"), 512, 512);
	}
	if (!ONLY) {
		const cells = ITEMS.map((it) => `<div style="text-align:center;font:14px sans-serif"><img src="png/${it.file}.png" style="width:180px;height:180px"><br>${it.file}</div>`).join("");
		fs.writeFileSync(tmp, `<!doctype html><html><head><meta charset="utf-8"></head><body style="margin:0;padding:20px;background:#e3e5e8;overflow:hidden"><div style="display:flex;flex-wrap:wrap;gap:14px">${cells}</div></body></html>`);
		shot(tmp, path.join(OUT, "preview.png"), 1600, 1300);
	}
	fs.unlinkSync(tmp);
	console.log("done", ONLY || ITEMS.length);
}
