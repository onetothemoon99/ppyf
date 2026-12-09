// v2 (2026-12-06, เกมใหม่ universe 10781483581): กรอบรูปโล่ (shield) แทนเหรียญกลม · ไอคอนข้างในยกมาจาก art/badges/generate.js
// Roblox ตัดรูปตราเป็นวงกลม → โล่ทั้งอันต้องอยู่ในวงกลมรัศมี 256 (มุมนอกโล่ = สีพื้น)
// ใช้: node art/badges/v2/generate.js  (ONLY=<file> วาดอันเดียว)
// เพิ่มตรา: เพิ่มขั้นใน TIERS (สีขอบ) แล้วเพิ่มแถวใน BADGES พร้อมฟังก์ชันวาดไอคอน

const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");

const OUT = __dirname;
const CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe";
const INK = "#3b2a20";
const FONT = "'Arial Black','Segoe UI Black',sans-serif";

const TIERS = {
	1: { light: "#f6c08f", mid: "#c9743a", dark: "#7d3f1b", ribbon: "#b5602a", stars: 1 }, // ทองแดง
	2: { light: "#ffffff", mid: "#bcc7d6", dark: "#6f7d92", ribbon: "#7f8ea6", stars: 2 }, // เงิน
	3: { light: "#fff3a8", mid: "#ffc62e", dark: "#b8730a", ribbon: "#e0940f", stars: 3 }, // ทอง
	4: { light: "#eafdff", mid: "#6fd6f7", dark: "#2377bd", ribbon: "#2a93d6", stars: 4 }, // เพชร
	5: { light: "#ffe0f4", mid: "#d65cff", dark: "#6b1fa8", ribbon: "#a033d6", stars: 5 }, // ตำนาน (ม่วง)
	6: { light: "#ffe6e6", mid: "#ff5a6e", dark: "#9c1030", ribbon: "#d92b45", stars: 6 }, // ทับทิม
	7: { light: "#f1ecff", mid: "#7b5cff", dark: "#2a1a6e", ribbon: "#5b3bd6", stars: 7, rainbow: true }, // สายรุ้ง (สูงสุด)
	welcome: { light: "#ffe6f0", mid: "#ff94bb", dark: "#c94f86", ribbon: "#ee5f98", stars: 0, hearts: 3 }, // ตราพิเศษ ยินดีต้อนรับ
};

const RAINBOW = ["#ff5a6e", "#ffb02e", "#ffe94f", "#6fd05a", "#4db8ff", "#a05cff", "#ff7ad9"]
	.map((c, i) => `<stop offset="${(i / 6).toFixed(3)}" stop-color="${c}"/>`).join("");

// ---------- ชิ้นส่วนพื้นฐาน ----------
function star(cx, cy, r, fill) {
	const pts = [];
	for (let i = 0; i < 10; i++) {
		const a = -Math.PI / 2 + (i * Math.PI) / 5;
		const rr = i % 2 ? r * 0.48 : r;
		pts.push(`${(cx + rr * Math.cos(a)).toFixed(1)},${(cy + rr * Math.sin(a)).toFixed(1)}`);
	}
	return `<polygon points="${pts.join(" ")}" fill="${fill}" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>`;
}

function leaf(x, y, len, w, deg, fill = "url(#leaf)") {
	return `<g transform="translate(${x} ${y}) rotate(${deg})">
		<path d="M0,0 C${w},${-len * 0.25} ${w * 0.85},${-len * 0.8} 0,${-len} C${-w * 0.85},${-len * 0.8} ${-w},${-len * 0.25} 0,0Z"
			fill="${fill}" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M0,${-len * 0.12} L0,${-len * 0.72}" stroke="#3f9a3c" stroke-width="6" stroke-linecap="round" fill="none"/>
	</g>`;
}

function stem(d) {
	return `<path d="${d}" fill="none" stroke="${INK}" stroke-width="26" stroke-linecap="round"/>
		<path d="${d}" fill="none" stroke="#58c04e" stroke-width="12" stroke-linecap="round"/>`;
}

function soil() {
	return `<path d="M128,348 Q256,276 384,348 Q256,382 128,348Z" fill="#8a5a35" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M170,334 Q256,298 330,330" fill="none" stroke="#b07a4c" stroke-width="10" stroke-linecap="round"/>`;
}

function heart(cx, cy, r, fill) {
	return `<path transform="translate(${cx} ${cy}) scale(${r / 20})" d="M0,18 C-30,-4 -20,-24 -8,-22 C-3,-21 0,-16 0,-13 C0,-16 3,-21 8,-22 C20,-24 30,-4 0,18Z"
		fill="${fill}" stroke="${INK}" stroke-width="${80 / r}" stroke-linejoin="round"/>`;
}

function bubble(x, y, r) {
	return `<circle cx="${x}" cy="${y}" r="${r}" fill="#ffffff66" stroke="#ffffff" stroke-width="5"/>
		<circle cx="${x - r * 0.3}" cy="${y - r * 0.3}" r="${r * 0.22}" fill="#fff"/>`;
}

// ไข่ จุดศูนย์กลาง x,y สูงประมาณ r*2.5
function egg(x, y, r, fill, shine = "#ffffffcc", deg = 0) {
	return `<g transform="translate(${x} ${y}) rotate(${deg})">
		<path d="M0,${-r * 1.3} C${r * 0.75},${-r * 1.3} ${r},${-r * 0.1} ${r},${r * 0.28} C${r},${r * 0.9} ${r * 0.55},${r * 1.2} 0,${r * 1.2} C${-r * 0.55},${r * 1.2} ${-r},${r * 0.9} ${-r},${r * 0.28} C${-r},${-r * 0.1} ${-r * 0.75},${-r * 1.3} 0,${-r * 1.3}Z"
			fill="${fill}" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<ellipse cx="${-r * 0.36}" cy="${-r * 0.42}" rx="${r * 0.17}" ry="${r * 0.32}" fill="${shine}" transform="rotate(16 ${-r * 0.36} ${-r * 0.42})"/>
	</g>`;
}

// รังฟางด้านหน้า วางทับก้นไข่
function nest(y = 330) {
	let straw = "";
	for (let i = 0; i < 15; i++) {
		const x = 128 + i * 18.2;
		straw += `<path d="M${x},${y + 12} L${x + (i % 2 ? 26 : -22)},${y - 22}" stroke="${i % 3 ? "#f7d774" : "#e0a93a"}" stroke-width="9" stroke-linecap="round"/>`;
	}
	return `<path d="M108,${y} Q256,${y - 44} 404,${y} Q392,${y + 62} 256,${y + 62} Q120,${y + 62} 108,${y}Z" fill="#d99a3a" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>${straw}`;
}

function sparkle(x, y, r, fill = "#fff") {
	return `<path d="M${x},${y - r} Q${x + r * 0.14},${y - r * 0.14} ${x + r},${y} Q${x + r * 0.14},${y + r * 0.14} ${x},${y + r} Q${x - r * 0.14},${y + r * 0.14} ${x - r},${y} Q${x - r * 0.14},${y - r * 0.14} ${x},${y - r}Z" fill="${fill}"/>`;
}

// ดาวใหญ่ขอบหนา ใช้กับหมวดเลเวล
function bigStar(cx, cy, r, fill) {
	const pts = [];
	for (let i = 0; i < 10; i++) {
		const a = -Math.PI / 2 + (i * Math.PI) / 5;
		const rr = i % 2 ? r * 0.52 : r;
		pts.push(`${(cx + rr * Math.cos(a)).toFixed(1)},${(cy + rr * Math.sin(a)).toFixed(1)}`);
	}
	return `<polygon points="${pts.join(" ")}" fill="${fill}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>`;
}

// ปีกทองด้านซ้าย โคนปีกอยู่ที่ x,y (mirror = ปีกขวา สะท้อนรอบกลางรูป)
function wing(x, y, mirror = false) {
	const tf = mirror ? ` transform="translate(512 0) scale(-1 1)"` : "";
	// ขนปีก 4 เส้น โค้งมน ชี้ออกด้านซ้ายบน วาดขอบรวมก่อนแล้วค่อยเติมสี
	const feathers = [[188, 128], [206, 120], [224, 104], [242, 84]].map(([deg, len]) => {
		const a = (deg * Math.PI) / 180;
		const cx = (x + Math.cos(a) * len * 0.5).toFixed(1), cy = (y + Math.sin(a) * len * 0.5).toFixed(1);
		return `<ellipse cx="${cx}" cy="${cy}" rx="${len * 0.5}" ry="19" transform="rotate(${deg} ${cx} ${cy})"/>`;
	}).join("");
	return `<g${tf}><g fill="${INK}" stroke="${INK}" stroke-width="18">${feathers}</g><g fill="url(#gold)">${feathers}</g>
		<path d="M${x - 14},${y - 10} C${x - 40},${y - 34} ${x - 66},${y - 62} ${x - 80},${y - 92}" fill="none" stroke="#fff6c4" stroke-width="6" stroke-linecap="round"/></g>`;
}

function crown(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})">
		<path d="M-54,34 L-64,-26 L-28,4 L0,-44 L28,4 L64,-26 L54,34Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<circle cx="0" cy="10" r="10" fill="#ff5f8f" stroke="${INK}" stroke-width="5"/>
	</g>`;
}

// หยดน้ำ ปลายแหลมด้านบน
function drop(x, y, r) {
	return `<path d="M${x},${y - r * 1.7} Q${x + r * 1.1},${y - r * 0.2} ${x},${y + r} Q${x - r * 1.1},${y - r * 0.2} ${x},${y - r * 1.7}Z" fill="#6fd0ff" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>`;
}

// บัวรดน้ำ ปากพวยอยู่ขวาบน
function wateringCan(fill) {
	return `<path d="M318,266 L380,190" stroke="${INK}" stroke-width="32" stroke-linecap="round"/>
		<path d="M318,266 L380,190" stroke="${fill}" stroke-width="16" stroke-linecap="round"/>
		<ellipse cx="390" cy="178" rx="30" ry="15" transform="rotate(-50 390 178)" fill="${fill}" stroke="${INK}" stroke-width="9"/>
		<path d="M198,214 C138,214 132,306 194,308" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round"/>
		<path d="M198,214 C138,214 132,306 194,308" fill="none" stroke="${fill}" stroke-width="14" stroke-linecap="round"/>
		<path d="M186,206 H330 L316,338 Q256,356 200,338Z" fill="${fill}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<rect x="176" y="190" width="164" height="26" rx="12" fill="${fill}" stroke="${INK}" stroke-width="9"/>
		<path d="M206,236 C210,280 214,306 222,324" fill="none" stroke="#ffffff88" stroke-width="11" stroke-linecap="round"/>`;
}

// มะม่วงสุก เอียงได้
function mango(x, y, s = 1, deg = 0) {
	return `<g transform="translate(${x} ${y}) rotate(${deg}) scale(${s})">
		<path d="M0,-38 C30,-40 40,-6 32,18 C24,42 -6,48 -24,34 C-40,20 -36,-36 0,-38Z" fill="url(#mango)" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<ellipse cx="-10" cy="-14" rx="7" ry="13" fill="#ffffffaa" transform="rotate(20 -10 -14)"/>
		<path d="M0,-38 C8,-54 26,-58 36,-52 C28,-40 12,-36 0,-38Z" fill="#6fd05a" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>
	</g>`;
}

// ตะกร้อสอยมะม่วง ไม้ไผ่เฉียงจากซ้ายล่างไปขวาบน ตะกร้าที่ปลาย
function picker(fill = "#e0b85a", fruits = 1) {
	let inBasket = "";
	if (fruits >= 1) inBasket += mango(356, 100, 0.62, 10);
	if (fruits >= 2) inBasket += mango(322, 108, 0.55, -20);
	return `<path d="M136,410 L332,150" stroke="${INK}" stroke-width="28" stroke-linecap="round"/>
		<path d="M136,410 L332,150" stroke="${fill}" stroke-width="13" stroke-linecap="round"/>
		<path d="M192,336 l12,9 M236,278 l12,9 M280,220 l12,9" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>
		<path d="M136,410 L168,368" stroke="#d93b3b" stroke-width="16" stroke-linecap="round"/>
		<path d="M296,128 Q336,206 400,140" fill="#c98a3a" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M314,150 L352,180 M340,138 L366,176 M366,132 L382,160" stroke="#8a5a35" stroke-width="5" stroke-linecap="round"/>
		${inBasket}
		<ellipse cx="348" cy="134" rx="54" ry="15" transform="rotate(-14 348 134)" fill="none" stroke="${INK}" stroke-width="9"/>`;
}

// หน้ากากโจรสีดำ
function thiefMask(x, y, s = 1) {
	return `<g transform="translate(${x} ${y}) scale(${s})">
		<path d="M-70,-6 C-40,-30 40,-30 70,-6 C66,18 30,26 0,14 C-30,26 -66,18 -70,-6Z" fill="#2b2b3a" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<ellipse cx="-30" cy="-2" rx="16" ry="11" fill="#fff" stroke="${INK}" stroke-width="5"/><circle cx="-27" cy="-1" r="6" fill="${INK}"/>
		<ellipse cx="30" cy="-2" rx="16" ry="11" fill="#fff" stroke="${INK}" stroke-width="5"/><circle cx="33" cy="-1" r="6" fill="${INK}"/>
		<path d="M66,-8 C86,-14 96,-4 100,8 M66,-2 C82,4 88,14 86,26" fill="none" stroke="#2b2b3a" stroke-width="9" stroke-linecap="round"/>
	</g>`;
}

// ลูกศรชี้ขึ้น ปลายอยู่ที่ x,y
function upArrow(x, y, w, h, fill) {
	const hw = w / 2;
	const sw = w * 0.24;
	const head = h * 0.5;
	return `<path d="M${x},${y} L${x + hw},${y + head} H${x + sw} V${y + h} H${x - sw} V${y + head} H${x - hw}Z"
		fill="${fill}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>`;
}

// ปลาหันขวา จุดศูนย์กลาง 0,0 ยาวประมาณ 340
function fish(x, y, scale, deg, c) {
	return `<g transform="translate(${x} ${y}) rotate(${deg}) scale(${scale})">
		<path d="M-96,0 L-178,-62 Q-146,0 -178,62Z" fill="${c.fin}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-40,-58 Q0,-122 58,-62Z" fill="${c.fin}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-22,58 Q6,104 44,58Z" fill="${c.fin}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-122,0 C-66,-82 72,-84 136,0 C72,84 -66,82 -122,0Z" fill="${c.body}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M-96,20 C-40,62 62,62 118,18 C60,36 -40,38 -96,20Z" fill="${c.belly}"/>
		<path d="M48,-44 Q24,0 48,44" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>
		<path d="M-4,-8 Q-34,16 -6,32 Q2,12 -4,-8Z" fill="${c.fin}" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<circle cx="84" cy="-14" r="20" fill="#fff" stroke="${INK}" stroke-width="7"/>
		<circle cx="90" cy="-13" r="10" fill="${INK}"/>
		<circle cx="94" cy="-18" r="4" fill="#fff"/>
		<path d="M114,20 Q124,24 130,14" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round"/>
	</g>`;
}

// ---------- ไอคอนแต่ละตรา ----------
const ICONS = {
	plant1: () => `${stem("M256,330 C256,290 256,260 256,214")}
		${leaf(256, 226, 124, 62, -56)}${leaf(256, 226, 124, 62, 56)}${soil()}`,
	plant2: () => `${stem("M256,330 C256,270 256,210 256,150")}
		${leaf(256, 282, 112, 54, -72)}${leaf(256, 282, 112, 54, 72)}
		${leaf(256, 214, 104, 50, -56)}${leaf(256, 214, 104, 50, 56)}
		${leaf(256, 170, 92, 46, 0)}${soil()}`,
	plant3: () => {
		let petals = "";
		for (let i = 0; i < 14; i++) {
			petals += `<path transform="rotate(${(i * 360) / 14} 256 176)" d="M256,176 C226,136 234,96 256,84 C278,96 286,136 256,176Z"
				fill="#ffd21f" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>`;
		}
		return `${stem("M256,330 C256,290 256,250 256,190")}
			${leaf(256, 300, 106, 50, -66)}${leaf(256, 300, 106, 50, 66)}
			${petals}<circle cx="256" cy="176" r="48" fill="#7a4620" stroke="${INK}" stroke-width="8"/>
			<circle cx="256" cy="176" r="28" fill="#5a3216"/>
			<circle cx="243" cy="162" r="7" fill="#a86a35"/>${soil()}`;
	},
	plant4: () => {
		const blob = (x, y, r, c) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="${INK}" stroke-width="9"/>`;
		const fruit = (x, y) => `<circle cx="${x}" cy="${y}" r="17" fill="#ff5f5f" stroke="${INK}" stroke-width="6"/><circle cx="${x - 5}" cy="${y - 6}" r="4" fill="#fff"/>`;
		return `<path d="M226,340 C236,290 232,250 226,206 L286,206 C280,250 276,290 286,340Z" fill="#9a6235" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
			${blob(164, 206, 62, "#58c04e")}${blob(348, 206, 62, "#58c04e")}${blob(204, 134, 66, "#6fd05a")}${blob(310, 134, 66, "#6fd05a")}
			${blob(256, 192, 88, "#7fdc62")}
			<ellipse cx="226" cy="150" rx="34" ry="18" fill="#c5f59a"/>
			${fruit(180, 224)}${fruit(330, 226)}${fruit(256, 244)}${fruit(292, 148)}${fruit(208, 104)}${soil()}`;
	},
	level1: () => `${upArrow(256, 92, 190, 250, "url(#up)")}`,
	level2: () => `${upArrow(176, 150, 130, 190, "url(#up)")}${upArrow(336, 150, 130, 190, "url(#up)")}${upArrow(256, 84, 160, 256, "url(#up)")}`,
	level3: () => `${bigStar(256, 226, 124, "url(#gold)")}
		<g transform="translate(256 96)">
			<path d="M-72,44 L-86,-26 L-40,8 L0,-48 L40,8 L86,-26 L72,44Z" fill="url(#gold)" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
			<circle cx="0" cy="16" r="12" fill="#ff5f8f" stroke="${INK}" stroke-width="6"/>
		</g>`,
	time1: () => {
		let ticks = "";
		for (let i = 0; i < 12; i++) {
			ticks += `<path transform="rotate(${i * 30} 256 226)" d="M256,${i % 3 ? 130 : 126} V${i % 3 ? 144 : 156}" stroke="${INK}" stroke-width="${i % 3 ? 7 : 11}" stroke-linecap="round"/>`;
		}
		return `<path d="M160,322 L134,356 M352,322 L378,356" stroke="${INK}" stroke-width="16" stroke-linecap="round"/>
			<circle cx="148" cy="118" r="44" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>
			<circle cx="364" cy="118" r="44" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>
			<circle cx="256" cy="226" r="122" fill="#ff7a6b" stroke="${INK}" stroke-width="10"/>
			<circle cx="256" cy="226" r="102" fill="#fff8ea" stroke="${INK}" stroke-width="8"/>
			${ticks}
			<path d="M256,226 V158 M256,226 L306,256" stroke="${INK}" stroke-width="13" stroke-linecap="round"/>
			<circle cx="256" cy="226" r="11" fill="#ff5f8f" stroke="${INK}" stroke-width="6"/>`;
	},
	time2: () => `<path d="M186,120 C186,196 226,206 240,226 C226,246 186,256 186,332 H326 C326,256 286,246 272,226 C286,206 326,196 326,120Z" fill="#dff6ff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M204,158 H308 C302,196 272,204 256,222 C240,204 210,196 204,158Z" fill="#ffd25e"/>
		<path d="M204,318 C214,282 238,270 256,258 C274,270 298,282 308,318Z" fill="#ffd25e"/>
		<path d="M256,222 V262" stroke="#ffd25e" stroke-width="7" stroke-linecap="round"/>
		<rect x="160" y="88" width="192" height="36" rx="16" fill="#b5602a" stroke="${INK}" stroke-width="10"/>
		<rect x="160" y="328" width="192" height="36" rx="16" fill="#b5602a" stroke="${INK}" stroke-width="10"/>`,
	egg1: () => `${egg(256, 228, 76, "#fff6e6")}${nest(306)}`,
	egg2: () => `${egg(176, 244, 56, "#ffe9c9", "#ffffffcc", -12)}${egg(336, 244, 56, "#fff6e6", "#ffffffcc", 12)}${egg(256, 208, 68, "#fff6e6")}${nest(306)}`,
	egg3: () => `${egg(256, 208, 92, "url(#gold)", "#fffbe0")}${nest(306)}`,
	fish3: () => `${fish(240, 250, 0.95, -8, { body: "#ffcc33", belly: "#fff2ad", fin: "#f28c1e" })}
		<g transform="translate(326 142) rotate(8)">
			<path d="M-54,34 L-64,-26 L-28,4 L0,-44 L28,4 L64,-26 L54,34Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<circle cx="0" cy="10" r="10" fill="#ff5f8f" stroke="${INK}" stroke-width="5"/>
		</g>`,
	welcome: () => `
		<circle cx="146" cy="214" r="19" fill="#9a6a45" stroke="${INK}" stroke-width="9"/>
		<circle cx="366" cy="214" r="19" fill="#9a6a45" stroke="${INK}" stroke-width="9"/>
		<circle cx="146" cy="215" r="8" fill="#e6b58f"/><circle cx="366" cy="215" r="8" fill="#e6b58f"/>
		<ellipse cx="256" cy="250" rx="124" ry="96" fill="#a8744c" stroke="${INK}" stroke-width="10"/>
		<ellipse cx="256" cy="284" rx="100" ry="58" fill="#f4dcc2"/>
		<path d="M176,282 L136,272 M176,296 L134,300 M336,282 L376,272 M336,296 L378,300" fill="none" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>
		<ellipse cx="184" cy="274" rx="20" ry="12" fill="#ff9db4" opacity=".8"/>
		<ellipse cx="328" cy="274" rx="20" ry="12" fill="#ff9db4" opacity=".8"/>
		<circle cx="210" cy="238" r="17" fill="${INK}"/><circle cx="216" cy="232" r="6" fill="#fff"/>
		<circle cx="302" cy="238" r="17" fill="${INK}"/><circle cx="308" cy="232" r="6" fill="#fff"/>
		<ellipse cx="256" cy="264" rx="18" ry="13" fill="${INK}"/><ellipse cx="250" cy="260" rx="5" ry="3" fill="#fff"/>
		<path d="M256,277 V288 M256,288 Q238,306 220,292 M256,288 Q274,306 292,292" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round"/>
		<ellipse cx="256" cy="158" rx="138" ry="28" fill="#f5cf6b" stroke="${INK}" stroke-width="10"/>
		<path d="M184,156 Q188,86 256,84 Q324,86 328,156 Q256,178 184,156Z" fill="#fbdf8d" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M185,132 Q256,152 327,132 L328,156 Q256,178 184,156Z" fill="#e8574a" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<g transform="rotate(14 396 262)">
			<circle cx="396" cy="262" r="35" fill="#a8744c" stroke="${INK}" stroke-width="9"/>
			<ellipse cx="396" cy="272" rx="15" ry="12" fill="#f4dcc2"/>
			<circle cx="376" cy="248" r="7" fill="#f4dcc2"/><circle cx="396" cy="240" r="7" fill="#f4dcc2"/><circle cx="416" cy="248" r="7" fill="#f4dcc2"/>
		</g>`,
	// ต้นไม้ทองคำ ผลเป็นอัญมณี
	plant5: () => {
		const blob = (x, y, r, c) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="${INK}" stroke-width="9"/>`;
		const gem = (x, y, c) => `<path d="M${x},${y - 20} L${x + 17},${y - 4} L${x},${y + 20} L${x - 17},${y - 4}Z" fill="${c}" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/><path d="M${x - 6},${y - 10} L${x},${y - 15} L${x + 3},${y - 6}Z" fill="#fff"/>`;
		return `<path d="M226,340 C236,290 232,250 226,206 L286,206 C280,250 276,290 286,340Z" fill="#c98a2e" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
			${blob(164, 206, 62, "#f2a91c")}${blob(348, 206, 62, "#f2a91c")}${blob(204, 134, 66, "#ffc62e")}${blob(310, 134, 66, "#ffc62e")}
			${blob(256, 192, 88, "url(#gold)")}
			<ellipse cx="226" cy="150" rx="34" ry="18" fill="#fff6c4"/>
			${gem(180, 222, "#ff4f7a")}${gem(330, 224, "#4fd6ff")}${gem(256, 244, "#6cf06a")}${gem(292, 146, "#c77dff")}${gem(208, 102, "#ff4f7a")}${soil()}`;
	},
	// ถังใส่ปลาล้น
	fish4: () => `${fish(186, 150, 0.56, -58, { body: "#ff9f43", belly: "#ffe0b0", fin: "#ff6f3c" })}
		${fish(326, 150, 0.56, -122, { body: "#4db8ff", belly: "#d5f2ff", fin: "#2384e8" })}
		${fish(256, 128, 0.62, -90, { body: "#ffcc33", belly: "#fff2ad", fin: "#f28c1e" })}
		<path d="M140,236 H372 L346,368 H166Z" fill="#9a6235" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M150,282 H362 M158,326 H354" stroke="${INK}" stroke-width="8"/>
		<path d="M150,282 H362" stroke="#c98a5a" stroke-width="3"/>
		<rect x="128" y="222" width="256" height="30" rx="14" fill="#c98a5a" stroke="${INK}" stroke-width="10"/>`,
	// ไข่คริสตัลสวมมงกุฎ
	egg4: () => `${egg(256, 222, 90, "#bff0ff", "#ffffff")}
		<path d="M256,140 L296,196 L256,252 L216,196Z" fill="#8edcf7" opacity=".7"/>
		<path d="M256,140 L296,196 L256,196Z" fill="#ffffff" opacity=".6"/>
		<path d="M216,196 L256,252 L256,196Z" fill="#5fb8e0" opacity=".5"/>
		<g transform="translate(256 98)">
			<path d="M-54,34 L-64,-26 L-28,4 L0,-44 L28,4 L64,-26 L54,34Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<circle cx="0" cy="10" r="10" fill="#ff5f8f" stroke="${INK}" stroke-width="5"/>
		</g>${nest(306)}`,
	// ถ้วยรางวัลมีดาว
	level4: () => `<path d="M176,128 C110,128 104,212 186,228" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round"/>
		<path d="M176,128 C110,128 104,212 186,228" fill="none" stroke="#ffc62e" stroke-width="14" stroke-linecap="round"/>
		<path d="M336,128 C402,128 408,212 326,228" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round"/>
		<path d="M336,128 C402,128 408,212 326,228" fill="none" stroke="#ffc62e" stroke-width="14" stroke-linecap="round"/>
		<path d="M226,262 H286 L296,318 H216Z" fill="#e0940f" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<rect x="180" y="314" width="152" height="38" rx="12" fill="#b5602a" stroke="${INK}" stroke-width="10"/>
		<path d="M160,100 H352 C352,214 312,270 256,270 C200,270 160,214 160,100Z" fill="url(#gold)" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M184,120 C186,180 204,222 226,240" fill="none" stroke="#fff6c4" stroke-width="12" stroke-linecap="round"/>
		${bigStar(256, 172, 50, "#fff3a0")}`,
	// พระอาทิตย์กับพระจันทร์ (เล่นทั้งวันทั้งคืน)
	time3: () => {
		let rays = "";
		for (let i = 0; i < 10; i++) {
			rays += `<path transform="rotate(${i * 36 + 18} 206 220)" d="M196,104 L206,74 L216,104Z" fill="#ffb02e" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>`;
		}
		return `${rays}<circle cx="206" cy="220" r="104" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>
			<circle cx="172" cy="210" r="11" fill="${INK}"/><circle cx="236" cy="210" r="11" fill="${INK}"/>
			<path d="M180,246 Q206,268 232,246" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>
			<ellipse cx="160" cy="240" rx="14" ry="8" fill="#ff9db4"/><ellipse cx="252" cy="240" rx="14" ry="8" fill="#ff9db4"/>
			<path d="M330,170 A92,92 0 1,0 386,326 A72,72 0 1,1 330,170Z" fill="#e8eeff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
			<circle cx="328" cy="268" r="9" fill="#c8d2f0"/><circle cx="346" cy="300" r="6" fill="#c8d2f0"/>`;
	},
	// ลูกโลกสีเขียวมีต้นกล้ายักษ์
	plant6: () => `${stem("M256,150 C256,120 256,100 256,70")}
		${leaf(256, 96, 110, 56, -60)}${leaf(256, 96, 110, 56, 60)}
		<circle cx="256" cy="240" r="110" fill="#4db8ff" stroke="${INK}" stroke-width="10"/>
		<g clip-path="url(#globe)">
			<path d="M150,190 C180,160 230,170 240,200 C250,230 210,250 200,280 C190,310 150,300 140,270Z" fill="#6fd05a" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
			<path d="M270,150 C320,140 360,180 352,220 C340,250 300,240 290,270 C282,300 300,330 270,345 C250,320 262,280 248,250 C236,220 250,170 270,150Z" fill="#7fdc62" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		</g>
		<ellipse cx="212" cy="188" rx="30" ry="16" fill="#ffffff66" transform="rotate(-30 212 188)"/>`,
	// วาฬพ่นน้ำ
	fish5: () => `<path d="M256,150 C246,112 222,96 204,104 M256,150 C266,112 290,96 308,104 M256,150 V96" fill="none" stroke="#ffffff" stroke-width="14" stroke-linecap="round"/>
		<circle cx="204" cy="104" r="12" fill="#bff0ff"/><circle cx="308" cy="104" r="12" fill="#bff0ff"/><circle cx="256" cy="90" r="13" fill="#bff0ff"/>
		<path d="M374,236 L432,188 Q424,240 440,282Z" fill="#5a6fd6" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M110,250 C110,180 180,150 256,150 C330,150 390,190 390,250 C390,310 330,334 250,334 C170,334 110,310 110,250Z" fill="#6f86f0" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M122,272 C150,320 340,326 380,276 C330,300 180,302 122,272Z" fill="#dfe6ff" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M220,286 Q250,320 284,290" fill="#5a6fd6" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<circle cx="168" cy="226" r="16" fill="#fff" stroke="${INK}" stroke-width="7"/><circle cx="164" cy="228" r="8" fill="${INK}"/>
		<path d="M128,262 Q146,272 162,262" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round"/>
		<ellipse cx="146" cy="250" rx="12" ry="7" fill="#ff9db4"/>`,
	// กองไข่ทองสวมมงกุฎ
	egg5: () => `${egg(150, 268, 42, "url(#gold)", "#fffbe0", -22)}${egg(362, 268, 42, "url(#gold)", "#fffbe0", 22)}
		${egg(196, 240, 46, "#fff6e6", "#ffffffcc", -10)}${egg(316, 240, 46, "#fff6e6", "#ffffffcc", 10)}
		${egg(256, 206, 56, "url(#gold)", "#fffbe0")}
		<g transform="translate(256 98)">
			<path d="M-54,34 L-64,-26 L-28,4 L0,-44 L28,4 L64,-26 L54,34Z" fill="url(#gold)" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<circle cx="0" cy="10" r="10" fill="#ff5f8f" stroke="${INK}" stroke-width="5"/>
		</g>${nest(306)}`,
	// มงกุฎใหญ่ในช่อมะกอก
	level5: () => {
		let laurel = "";
		for (let i = 0; i < 6; i++) {
			const y = 300 - i * 30;
			const x = 150 - Math.sin(i * 0.55) * 30;
			laurel += leaf(x, y, 54, 26, -40 - i * 6, "#6fd05a") + leaf(512 - x, y, 54, 26, 40 + i * 6, "#6fd05a");
		}
		return `<path d="M168,320 C110,280 104,200 140,140 M344,320 C402,280 408,200 372,140" fill="none" stroke="${INK}" stroke-width="10" stroke-linecap="round"/>
			${laurel}
			<path d="M172,290 L150,150 L210,206 L256,120 L302,206 L362,150 L340,290Z" fill="url(#gold)" stroke="${INK}" stroke-width="11" stroke-linejoin="round"/>
			<rect x="164" y="282" width="184" height="36" rx="10" fill="#e0940f" stroke="${INK}" stroke-width="10"/>
			<circle cx="150" cy="150" r="14" fill="#fff3a0" stroke="${INK}" stroke-width="7"/><circle cx="362" cy="150" r="14" fill="#fff3a0" stroke="${INK}" stroke-width="7"/>
			<circle cx="256" cy="116" r="16" fill="#fff3a0" stroke="${INK}" stroke-width="7"/>
			<path d="M256,206 L282,240 L256,274 L230,240Z" fill="#ff4f7a" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
			<circle cx="200" cy="300" r="9" fill="#4fd6ff" stroke="${INK}" stroke-width="5"/><circle cx="312" cy="300" r="9" fill="#4fd6ff" stroke="${INK}" stroke-width="5"/>`;
	},
	// บ้านฟาร์มมีหัวใจ
	time4: () => `<path d="M150,214 L256,120 L362,214" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round" stroke-linejoin="round"/>
		<path d="M174,206 H338 V340 H174Z" fill="#ff7a6b" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M150,214 L256,120 L362,214" fill="none" stroke="#b5602a" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>
		<path d="M226,340 V282 Q256,262 286,282 V340Z" fill="#fff8ea" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M226,282 L286,340 M286,282 L226,340" stroke="#e0b07a" stroke-width="6"/>
		${heart(256, 214, 34, "#ff5f8f")}`,
	// เกาะลอยฟ้ามีต้นไม้ยักษ์ออกผลทอง
	plant7: () => {
		const canopy = [[256, 140, 70], [188, 180, 52], [324, 180, 52], [206, 128, 42], [306, 128, 42], [256, 200, 52]];
		const outline = canopy.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}"/>`).join("");
		const fruits = [[218, 166, 13], [292, 146, 13], [256, 210, 13], [322, 200, 12], [184, 198, 12], [250, 110, 11]]
			.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="url(#gold)" stroke="${INK}" stroke-width="5"/>`).join("");
		return `<path d="M152,300 H360 L326,352 L290,344 L258,396 L226,348 L190,356Z" fill="#8a5a35" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
			<path d="M210,330 L224,342 M300,328 L288,340" stroke="#b07a4c" stroke-width="8" stroke-linecap="round"/>
			<path d="M140,300 Q256,270 372,300 Q256,324 140,300Z" fill="#6fd05a" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<path d="M238,300 L246,214 H266 L274,300Z" fill="#a0662f" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<g fill="${INK}" stroke="${INK}" stroke-width="20">${outline}</g>
			<g fill="url(#leaf)">${outline}</g>
			<ellipse cx="226" cy="104" rx="22" ry="12" fill="#ffffff55" transform="rotate(-25 226 104)"/>${fruits}`;
	},
	// ปลาคาร์ปทองสวมมงกุฎ มีตรีศูลด้านหลัง
	fish6: () => `<g transform="rotate(28 256 250)">
			<path d="M256,96 V410" stroke="${INK}" stroke-width="24" stroke-linecap="round"/>
			<path d="M256,96 V410" stroke="#ffc62e" stroke-width="10" stroke-linecap="round"/>
			<path d="M214,128 V92 M298,128 V92 M214,128 Q256,158 298,128" fill="none" stroke="${INK}" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>
			<path d="M214,128 V92 M298,128 V92 M214,128 Q256,158 298,128" fill="none" stroke="#ffc62e" stroke-width="9" stroke-linecap="round"/>
			<path d="M256,40 L272,80 H240Z M214,62 L226,94 H202Z M298,62 L310,94 H286Z" fill="#ffc62e" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		</g>
		${fish(250, 262, 0.92, -8, { body: "url(#gold)", belly: "#fff6c4", fin: "#ff6f3c" })}
		${crown(306, 182, 0.62)}`,
	// ไข่สายรุ้งมีปีกทอง
	egg6: () => `${wing(196, 214)}${wing(196, 214, true)}
		${egg(256, 214, 82, "url(#rainbow)", "#ffffffcc")}
		${sparkle(286, 190, 14)}${sparkle(230, 262, 10)}${nest(306)}`,
	// ดาวสายรุ้งมีปีก สวมมงกุฎ
	level6: () => `${wing(176, 236)}${wing(176, 236, true)}
		${bigStar(256, 236, 106, "url(#rainbow)")}
		${bigStar(256, 244, 40, "#fff3a0")}
		${crown(256, 112, 0.72)}`,
	// นาฬิกาทรายทอง ทรายเป็นหัวใจ
	time5: () => `<rect x="164" y="118" width="20" height="234" rx="8" fill="#b5602a" stroke="${INK}" stroke-width="8"/>
		<rect x="328" y="118" width="20" height="234" rx="8" fill="#b5602a" stroke="${INK}" stroke-width="8"/>
		<path d="M194,124 H318 C318,190 268,212 262,236 C268,260 318,282 318,348 H194 C194,282 244,260 250,236 C244,212 194,190 194,124Z" fill="#e6fbff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M212,150 H300 C294,186 262,206 256,222 C250,206 218,186 212,150Z" fill="url(#gold)"/>
		<path d="M256,222 V300" stroke="#ffc62e" stroke-width="6" stroke-linecap="round"/>
		<path d="M206,344 Q256,290 306,344Z" fill="url(#gold)"/>
		${heart(256, 316, 20, "#ff5f8f")}
		<path d="M210,140 C214,170 230,190 240,200" fill="none" stroke="#ffffffcc" stroke-width="7" stroke-linecap="round"/>
		<rect x="144" y="96" width="224" height="32" rx="14" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>
		<rect x="144" y="344" width="224" height="32" rx="14" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>`,
	// ช่วยรดน้ำเพื่อน: บัวฟ้า → บัวเขียวมีหัวใจ → บัวทองสวมมงกุฎ
	help1: () => `${wateringCan("#6fb7e8")}${drop(410, 236, 12)}${drop(436, 206, 10)}${drop(420, 276, 9)}`,
	help2: () => `${wateringCan("#6fd05a")}${heart(258, 276, 34, "#ff5f8f")}${drop(410, 236, 12)}${drop(436, 206, 10)}${drop(420, 276, 9)}`,
	help3: () => `${wateringCan("url(#gold)")}${heart(258, 276, 36, "#ff5f8f")}${crown(258, 150, 0.7)}${drop(410, 236, 12)}${drop(436, 206, 10)}${drop(420, 276, 9)}`,
	// ขโมยสำเร็จ: ตะกร้อ 1 ผล → 2 ผล + หน้ากาก → ตะกร้อทอง กองมะม่วง หน้ากาก มงกุฎ
	steal1: () => `${picker("#e0b85a", 1)}${mango(170, 230, 0.9, -14)}`,
	steal2: () => `${picker("#e0b85a", 2)}${thiefMask(150, 206, 0.85)}`,
	steal3: () => `${picker("url(#gold)", 2)}${mango(150, 318, 0.75, -20)}${mango(214, 330, 0.8, 12)}${mango(184, 278, 0.75, -4)}${thiefMask(148, 186, 0.8)}${crown(148, 124, 0.55)}`,
	fish1: () => `${fish(262, 228, 0.82, -6, { body: "#ff9f43", belly: "#ffe0b0", fin: "#ff6f3c" })}`,
	fish2: () => `${fish(248, 240, 0.92, -8, { body: "#4db8ff", belly: "#d5f2ff", fin: "#2384e8" })}`,
};

// ของที่วาดหลังไอคอน
const BEHIND = {
	welcome: () => {
		let rays = "";
		for (let i = 0; i < 12; i++) rays += `<path transform="rotate(${i * 30} 370 112)" d="M360,62 L370,30 L380,62Z" fill="#ffc62e"/>`;
		return `<g clip-path="url(#disc)">${rays}<circle cx="370" cy="112" r="44" fill="#ffd84f"/></g>`;
	},
};

// ของที่ไม่ใส่ขอบสติกเกอร์ (ฟองอากาศ)
const EXTRAS = {
	fish1: () => `${bubble(360, 128, 17)}${bubble(394, 176, 11)}`,
	fish2: () => `${bubble(384, 150, 21)}${bubble(350, 104, 14)}${bubble(148, 124, 15)}`,
	fish3: () => `${bubble(150, 120, 16)}${bubble(112, 176, 10)}${sparkle(208, 118, 18)}${sparkle(404, 250, 15)}`,
	level3: () => `${sparkle(112, 170, 22)}${sparkle(404, 176, 18)}${sparkle(392, 300, 14)}`,
	level2: () => `${sparkle(108, 150, 16)}${sparkle(404, 136, 14)}`,
	level1: () => `${sparkle(136, 170, 18)}${sparkle(374, 214, 14)}`,
	egg3: () => `${sparkle(136, 150, 26)}${sparkle(384, 128, 20)}${sparkle(400, 224, 14)}${sparkle(122, 240, 13)}`,
	egg4: () => `${sparkle(130, 170, 24)}${sparkle(390, 160, 20)}${sparkle(392, 250, 13)}`,
	plant5: () => `${sparkle(112, 120, 22)}${sparkle(404, 110, 18)}${sparkle(410, 280, 14)}${sparkle(104, 270, 13)}`,
	fish4: () => `${bubble(118, 150, 16)}${bubble(398, 120, 13)}${bubble(410, 176, 9)}`,
	level4: () => `${sparkle(112, 180, 22)}${sparkle(404, 260, 16)}${sparkle(116, 300, 12)}`,
	time3: () => `${sparkle(118, 96, 14, "#fffbe0")}${sparkle(420, 150, 16, "#fffbe0")}${sparkle(404, 330, 11, "#fffbe0")}`,
	plant6: () => `${sparkle(112, 140, 22)}${sparkle(404, 120, 18)}${sparkle(412, 300, 14)}${sparkle(100, 300, 13)}`,
	fish5: () => `${bubble(120, 150, 15)}${bubble(400, 130, 12)}${sparkle(410, 330, 14)}`,
	egg5: () => `${sparkle(126, 160, 24)}${sparkle(392, 150, 20)}${sparkle(404, 240, 13)}${sparkle(110, 240, 12)}`,
	level5: () => `${sparkle(106, 110, 18)}${sparkle(410, 104, 16)}`,
	time4: () => `${heart(140, 140, 16, "#ff9db4")}${heart(380, 136, 14, "#ff9db4")}${sparkle(410, 270, 13, "#fffbe0")}`,
	help1: () => `${sparkle(116, 140, 18)}${sparkle(120, 330, 12)}`,
	help2: () => `${sparkle(116, 140, 20)}${heart(118, 320, 14, "#ff9db4")}${sparkle(404, 330, 13)}`,
	help3: () => `${sparkle(110, 150, 22)}${heart(116, 320, 15, "#ff9db4")}${sparkle(404, 330, 15)}${sparkle(400, 110, 14)}`,
	steal1: () => `${sparkle(410, 270, 14)}`,
	steal2: () => `${sparkle(410, 270, 16)}${sparkle(118, 120, 12)}`,
	steal3: () => `${sparkle(410, 270, 18)}${sparkle(420, 340, 12)}${sparkle(112, 200, 14)}`,
	plant7: () => `${sparkle(110, 150, 22)}${sparkle(406, 130, 18)}${sparkle(412, 300, 14)}${sparkle(100, 290, 13)}`,
	fish6: () => `${bubble(112, 170, 15)}${bubble(130, 120, 10)}${sparkle(410, 320, 15)}${sparkle(104, 300, 12)}`,
	egg6: () => `${sparkle(120, 110, 18)}${sparkle(396, 104, 16)}`,
	level6: () => `${sparkle(112, 330, 14)}${sparkle(400, 330, 14)}`,
	time5: () => `${sparkle(106, 160, 18, "#fffbe0")}${sparkle(410, 150, 16, "#fffbe0")}${heart(104, 290, 14, "#ff9db4")}${heart(410, 290, 14, "#ff9db4")}`,
};

// ---------- ประกอบเหรียญ ----------
// รูปวาดเต็มวง (ตรายินดีต้อนรับ ใช้รูปปกเกม art/badges/source)
function artImage(b) {
	const data = fs.readFileSync(path.join(OUT, "..", "source", b.art)).toString("base64");
	return `<g clip-path="url(#disc)"><image href="data:image/webp;base64,${data}" x="${b.artX}" y="${b.artY}" width="${b.artSize}" height="${b.artSize}"/></g>`;
}

function background(cat) {
	if (cat === "help") {
		return `<circle cx="256" cy="256" r="206" fill="url(#orchard)"/>
			<g clip-path="url(#disc)">
				<circle cx="120" cy="300" r="70" fill="#4fae4a" opacity=".55"/><circle cx="400" cy="290" r="80" fill="#4fae4a" opacity=".55"/>
				<path d="M40,350 Q256,310 480,350 V480 H40Z" fill="#7fce55"/>
				<circle cx="160" cy="110" r="10" fill="#ffffffaa"/><circle cx="352" cy="96" r="7" fill="#ffffffaa"/>
			</g>`;
	}
	if (cat === "steal") {
		let stars = "";
		for (const [x, y, r] of [[120, 130, 5], [180, 90, 3], [300, 80, 4], [420, 200, 4], [100, 240, 3], [250, 120, 3]]) stars += `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff7c0"/>`;
		return `<circle cx="256" cy="256" r="206" fill="url(#night)"/>
			<g clip-path="url(#disc)">${stars}
				<path d="M412,96 A44,44 0 1,0 440,170 A34,34 0 1,1 412,96Z" fill="#fff3a0" opacity=".9"/>
				<circle cx="110" cy="330" r="80" fill="#24406a"/><circle cx="420" cy="340" r="90" fill="#24406a"/>
				<path d="M40,370 Q256,330 480,370 V480 H40Z" fill="#2f5a3a"/>
			</g>`;
	}
	if (cat === "level") {
		let dots = "";
		for (const [x, y, r] of [[110, 130, 6], [168, 92, 4], [352, 92, 5], [410, 150, 4], [96, 250, 4], [420, 262, 6], [150, 318, 4], [372, 330, 4]]) {
			dots += `<circle cx="${x}" cy="${y}" r="${r}" fill="#ffffffcc"/>`;
		}
		return `<circle cx="256" cy="256" r="206" fill="url(#dusk)"/><g clip-path="url(#disc)">${dots}</g>`;
	}
	if (cat === "time") {
		return `<circle cx="256" cy="256" r="206" fill="url(#mint)"/>
			<g clip-path="url(#disc)">
				<circle cx="256" cy="226" r="168" fill="#ffffff22"/>
				<ellipse cx="256" cy="430" rx="240" ry="90" fill="#ffffff33"/>
			</g>`;
	}
	if (cat === "egg") {
		return `<circle cx="256" cy="256" r="206" fill="url(#barn)"/>
			<g clip-path="url(#disc)">
				<g fill="none" stroke="#ffffff33" stroke-width="7">
					<path d="M40,120 H480 M40,190 H480 M40,260 H480 M170,50 V120 M340,50 V120 M250,120 V190 M90,120 V190 M420,120 V190 M170,190 V260 M340,190 V260"/>
				</g>
				<path d="M40,340 Q256,300 480,340 V480 H40Z" fill="#f2c866"/>
			</g>`;
	}
	if (cat === "plant") {
		return `<circle cx="256" cy="256" r="206" fill="url(#sky)"/>
			<g clip-path="url(#disc)">
				<ellipse cx="170" cy="150" rx="46" ry="20" fill="#fff" opacity=".85"/>
				<ellipse cx="350" cy="118" rx="36" ry="16" fill="#fff" opacity=".85"/>
				<path d="M40,320 Q170,250 280,306 T480,290 V480 H40Z" fill="#a8e36f"/>
				<path d="M40,360 Q200,300 480,350 V480 H40Z" fill="#7fce55"/>
			</g>`;
	}
	return `<circle cx="256" cy="256" r="206" fill="url(#water)"/>
		<g clip-path="url(#disc)" fill="none" stroke="#ffffff55" stroke-width="9" stroke-linecap="round">
			<path d="M60,140 q40,-22 80,0 t80,0"/>
			<path d="M280,92 q36,-20 72,0 t72,0"/>
			<path d="M300,340 q36,-20 72,0 t72,0"/>
			<path d="M60,316 q36,-20 72,0"/>
		</g>`;
}

// ---------- กรอบโล่ (v2) ----------
// ขอบนอกของโล่ (อยู่ในวงกลม r=256 ทุกจุด) และพื้นในโล่ (ใช้เป็น clip "disc" แทนวงกลมเดิม)
// STYLE=<ชื่อ> เลือกกรอบ (2026-12-06 ผู้ใช้ไม่เอาโล่ → ผู้ใช้เลือก "ธง 5 เหลี่ยม" = flag เป็นค่าเริ่มต้น): flag | shield | rosette | hex | wood | seal
const STYLE = process.env.STYLE || "flag";
function ring(n, r1, r2, cx = 256, cy = 256) {
	let p = "";
	for (let i = 0; i < n * 8; i++) {
		const a = (i / (n * 8)) * Math.PI * 2 - Math.PI / 2;
		const r = r1 + (r2 - r1) * (0.5 + 0.5 * Math.cos(a * n + Math.PI / 2 * 0 + n * Math.PI / 2));
		p += (i ? "L" : "M") + (cx + r * Math.cos(a)).toFixed(1) + "," + (cy + r * Math.sin(a)).toFixed(1);
	}
	return p + "Z";
}
function burst(n, r1, r2, cx = 256, cy = 256) {
	let p = "";
	for (let i = 0; i < n * 2; i++) {
		const a = (i / (n * 2)) * Math.PI * 2 - Math.PI / 2, r = i % 2 ? r1 : r2;
		p += (i ? "L" : "M") + (cx + r * Math.cos(a)).toFixed(1) + "," + (cy + r * Math.sin(a)).toFixed(1);
	}
	return p + "Z";
}
const CIRCLE_IN = "M68,256 A188,188 0 1,0 444,256 A188,188 0 1,0 68,256Z";
const arcStar = (dx) => { const a = -Math.PI / 2 + dx / 216; return [256 + 216 * Math.cos(a), 256 + 216 * Math.sin(a)]; };
const STYLES = {
	shield: { out: "M90,76 Q256,30 422,76 L422,246 Q414,398 256,490 Q98,398 90,246 Z", in: "M114,98 Q256,60 398,98 L398,246 Q390,382 256,462 Q122,382 114,246 Z",
		star: (dx) => [256 + dx, 54 + Math.pow(dx / 166, 2) * 22], fit: 0.9 },
	rosette: { out: ring(22, 226, 246), in: CIRCLE_IN, star: arcStar, fit: 0.88 }, // ริบบิ้นรางวัลงานวัด (ขอบหยัก)
	seal: { out: burst(24, 222, 248), in: CIRCLE_IN, star: arcStar, fit: 0.88 }, // ตราประทับแฉก
	hex: { out: "M256,16 L464,136 L464,376 L256,496 L48,376 L48,136Z", in: "M256,46 L438,151 L438,361 L256,466 L74,361 L74,151Z",
		star: (dx) => [256 + dx, 34 + Math.abs(dx) * 0.578], fit: 0.92 }, // หกเหลี่ยมอัญมณี
	wood: { out: "M120,78 H392 Q438,78 438,124 V378 Q438,424 392,424 H120 Q74,424 74,378 V124 Q74,78 120,78Z",
		in: "M138,102 H374 Q414,102 414,142 V362 Q414,400 374,400 H138 Q98,400 98,362 V142 Q98,102 138,102Z",
		star: (dx) => [256 + dx, 82], fit: 0.86, wood: true }, // ป้ายไม้ฟาร์ม
};
// ธง 5 เหลี่ยม แขวนจากคาน: บนตรง ข้างตรง ล่างเป็นปลายแหลม
STYLES.flag = { out: "M100,74 H412 V330 L256,492 L100,330 Z", in: "M122,96 H390 V320 L256,460 L122,320 Z",
	star: (dx) => [256 + dx, 52], fit: 0.88, pole: true };
const S = STYLES[STYLE];
// คานธง + ปุ่มปลายสองข้าง (สีตามระดับ)
function pole(t) {
	return `<rect x="92" y="60" width="328" height="24" rx="12" fill="url(#woodg)" stroke="${INK}" stroke-width="6"/>
		<rect x="104" y="64" width="304" height="6" rx="3" fill="#ffffff55"/>
		<circle cx="96" cy="72" r="19" fill="${t.mid}" stroke="${INK}" stroke-width="6"/><circle cx="90" cy="66" r="6" fill="#ffffff88"/>
		<circle cx="416" cy="72" r="19" fill="${t.mid}" stroke="${INK}" stroke-width="6"/><circle cx="410" cy="66" r="6" fill="#ffffff88"/>`;
}
const SHIELD_OUT = S.out;
const SHIELD_IN = S.in;

// ซี่แสงหลังโล่ (มุมนอกโล่ที่ Roblox ยังเห็นอยู่ในวงกลม)
function rays(t) {
	let out = "";
	for (let i = 0; i < 16; i++) {
		out += `<path transform="rotate(${i * 22.5} 256 256)" d="M246,256 L256,-10 L266,256Z" fill="${t.light}" opacity=".18"/>`;
	}
	return out;
}

// หมุดบนขอบโล่ ซ้าย-ขวา
// ป้ายไม้: ลายไม้ + มุมโลหะสีตามระดับ
function woodTrim(t) {
	let out = "";
	for (const y of [90, 412]) out += `<path d="M120,${y} H392" stroke="#7a4520" stroke-width="3" opacity=".5"/>`;
	for (const [x, y] of [[96, 100], [416, 100], [96, 402], [416, 402]]) out += `<circle cx="${x}" cy="${y}" r="14" fill="${t.mid}" stroke="${INK}" stroke-width="5"/><circle cx="${x}" cy="${y}" r="4" fill="${INK}"/>`;
	return out;
}
function rivets() {
	let out = "";
	for (const y of [120, 180, 240]) {
		for (const x of [102, 410]) out += `<circle cx="${x}" cy="${y}" r="6" fill="#ffffffaa" stroke="#00000033" stroke-width="2"/>`;
	}
	return out;
}

// ดาวบอกระดับ เรียงบนหัวโล่ · ตรายินดีต้อนรับใช้หัวใจ
function rankStars(tier) {
	if (TIERS[tier].hearts) {
		return heart(206, 58, 18, "#ff5f8f") + heart(256, 48, 22, "#ff5f8f") + heart(306, 58, 18, "#ff5f8f");
	}
	const n = TIERS[tier].stars;
	const gap = n >= 6 ? 36 : 42;
	let out = "";
	for (let i = 0; i < n; i++) {
		const dx = (i - (n - 1) / 2) * gap;
		// ตามความโค้งของหัวโล่ (Q256,30) ตรงกลางสูงกว่าข้าง
		const [x, y] = S.star(dx);
		out += star(x, y, n >= 6 ? 19 : 21, "#fff3a0");
	}
	return out;
}

// แถบป้ายพาดล่างโล่
function ribbon(label, t, thai) {
	const size = thai ? 44 : label.length >= 10 ? 33 : label.length >= 9 ? 38 : label.length >= 7 ? 46 : label.length >= 4 ? 54 : 62;
	const family = thai ? "'Leelawadee UI','Leelawadee',sans-serif" : FONT;
	return `<g>
		<path d="M140,392 L94,392 L110,418 L94,444 L140,444Z" fill="${t.dark}" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M372,392 L418,392 L402,418 L418,444 L372,444Z" fill="${t.dark}" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M118,380 Q256,366 394,380 L394,446 Q256,432 118,446 Z" fill="${t.ribbon}" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M130,388 Q256,376 382,388 L382,400 Q256,388 130,400 Z" fill="#ffffff44"/>
		<text x="256" y="${thai ? 428 : 434}" text-anchor="middle" font-family="${family}" font-size="${size}" font-weight="900"
			fill="#fff" stroke="${INK}" stroke-width="10" stroke-linejoin="round" paint-order="stroke">${label}</text>
	</g>`;
}

function badgeSvg(b) {
	const t = TIERS[b.tier];
	// ไอคอนเดิมวาดสำหรับวงกลม r=206 → ย่อนิดหนึ่งให้อยู่ในโล่ที่แคบกว่า
	const fit = `transform="translate(256 236) scale(${S.fit}) translate(-256 -236)"`;
	return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
	<defs>
		<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1">${t.rainbow ? RAINBOW + "</linearGradient><linearGradient id=\"rimOff\">" : ""}
			<stop offset="0" stop-color="${t.light}"/><stop offset=".3" stop-color="${t.mid}"/>
			<stop offset=".55" stop-color="${t.light}"/><stop offset=".8" stop-color="${t.mid}"/>
			<stop offset="1" stop-color="${t.dark}"/>
		</linearGradient>
		<radialGradient id="glow" cx=".5" cy=".45" r=".6"><stop offset="0" stop-color="${t.mid}"/><stop offset="1" stop-color="${t.dark}"/></radialGradient>
		<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8fdcff"/><stop offset="1" stop-color="#e6fbff"/></linearGradient>
		<linearGradient id="water" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7fe3f5"/><stop offset="1" stop-color="#1f8fd6"/></linearGradient>
		<linearGradient id="barn" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffb37a"/><stop offset="1" stop-color="#e8704a"/></linearGradient>
		<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff0a0"/><stop offset=".5" stop-color="#ffc62e"/><stop offset="1" stop-color="#e0940f"/></linearGradient>
		<linearGradient id="dusk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6a5cf0"/><stop offset="1" stop-color="#c77dff"/></linearGradient>
		<linearGradient id="mint" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3fc8b8"/><stop offset="1" stop-color="#a6f0d8"/></linearGradient>
		<linearGradient id="up" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b6f56a"/><stop offset="1" stop-color="#3fbf5a"/></linearGradient>
		<linearGradient id="leaf" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a9ec6c"/><stop offset="1" stop-color="#55bf4a"/></linearGradient>
		<linearGradient id="orchard" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d8f7b0"/><stop offset="1" stop-color="#7fd06a"/></linearGradient>
		<linearGradient id="night" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1f2660"/><stop offset="1" stop-color="#4a5bb0"/></linearGradient>
		<linearGradient id="mango" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff07a"/><stop offset=".6" stop-color="#ffc62e"/><stop offset="1" stop-color="#f08a1c"/></linearGradient>
		<linearGradient id="rainbow" x1="0" y1="0" x2="0" y2="1">${RAINBOW}</linearGradient>
		<clipPath id="disc"><path d="${SHIELD_IN}"/></clipPath>
		<clipPath id="globe"><circle cx="256" cy="240" r="105"/></clipPath>
		<filter id="sticker" x="-20%" y="-20%" width="140%" height="140%">
			<feMorphology in="SourceAlpha" operator="dilate" radius="7" result="fat"/>
			<feFlood flood-color="#ffffff"/><feComposite in2="fat" operator="in" result="edge"/>
			<feOffset in="fat" dy="7" result="low"/><feFlood flood-color="#00000055"/><feComposite in2="low" operator="in" result="shadow"/>
			<feMerge><feMergeNode in="shadow"/><feMergeNode in="edge"/><feMergeNode in="SourceGraphic"/></feMerge>
		</filter>
		<linearGradient id="woodg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d9a066"/><stop offset="1" stop-color="#9a5e2c"/></linearGradient>
		<filter id="drop" x="-10%" y="-10%" width="120%" height="120%"><feDropShadow dx="0" dy="8" stdDeviation="6" flood-color="#000" flood-opacity=".35"/></filter>
	</defs>
	<rect width="512" height="512" fill="url(#glow)"/>
	${rays(t)}
	${S.wood ? `<path d="${SHIELD_OUT}" transform="translate(0 6)" fill="#00000040"/>` : ""}<path d="${SHIELD_OUT}" fill="${S.wood ? "url(#woodg)" : "url(#rim)"}" stroke="${INK}" stroke-width="8" stroke-linejoin="round" filter="url(#drop)"/>
	${STYLE === "shield" ? rivets() : ""}${S.wood ? woodTrim(t) : ""}
	<path d="${SHIELD_IN}" fill="${t.dark}" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>
	<g clip-path="url(#disc)">${b.art ? artImage(b) : background(b.cat)}</g>
	<path d="${SHIELD_IN}" fill="none" stroke="#ffffff66" stroke-width="5" transform="translate(256 260) scale(0.975) translate(-256 -260)"/>
	<g ${fit}>
		${!b.art && BEHIND[b.icon] ? BEHIND[b.icon]() : ""}
		${b.art ? "" : `<g filter="url(#sticker)">${ICONS[b.icon]()}</g>`}
		${!b.art && EXTRAS[b.icon] ? EXTRAS[b.icon]() : ""}
	</g>
	${S.pole ? pole(t) : ""}
	${rankStars(b.tier)}
	${ribbon(b.label, t, b.thai)}
</svg>`;
}

// ---------- รายการตรา ----------
// 2026-12-06 ผู้ใช้สั่งเริ่มที่ 100: ลบขั้น 10 (plant/fish/egg/level/time) แล้วเลื่อนสีขึ้นมา 1 ระดับ ให้ขั้นแรกของทุกหมวด = ทองแดง 1 ดาว
const BADGES = [
	{ file: "plant_1_100", cat: "plant", tier: 1, label: "100", icon: "plant2" },
	{ file: "plant_2_1K", cat: "plant", tier: 2, label: "1,000", icon: "plant3" },
	{ file: "plant_3_10K", cat: "plant", tier: 3, label: "10,000", icon: "plant4" },
	{ file: "fish_1_100", cat: "fish", tier: 1, label: "100", icon: "fish2" },
	{ file: "fish_2_1K", cat: "fish", tier: 2, label: "1,000", icon: "fish3" },
	{ file: "egg_1_100", cat: "egg", tier: 1, label: "100", icon: "egg2" },
	{ file: "egg_2_1K", cat: "egg", tier: 2, label: "1,000", icon: "egg3" },
	{ file: "level_1_50", cat: "level", tier: 1, label: "Lv.50", icon: "level2" },
	{ file: "level_2_100", cat: "level", tier: 2, label: "Lv.100", icon: "level3" },
	{ file: "time_1_50h", cat: "time", tier: 1, label: "50 ชั่วโมง", icon: "time2", thai: true },
	{ file: "plant_4_100K", cat: "plant", tier: 4, label: "100,000", icon: "plant5" },
	{ file: "fish_3_10K", cat: "fish", tier: 3, label: "10,000", icon: "fish4" },
	{ file: "egg_3_10K", cat: "egg", tier: 3, label: "10,000", icon: "egg4" },
	{ file: "level_3_500", cat: "level", tier: 3, label: "Lv.500", icon: "level4" },
	{ file: "time_2_100h", cat: "time", tier: 2, label: "100 ชั่วโมง", icon: "time3", thai: true },
	{ file: "plant_5_1M", cat: "plant", tier: 5, label: "1,000,000", icon: "plant6" },
	{ file: "fish_4_100K", cat: "fish", tier: 4, label: "100,000", icon: "fish5" },
	{ file: "egg_4_100K", cat: "egg", tier: 4, label: "100,000", icon: "egg5" },
	{ file: "level_4_1000", cat: "level", tier: 4, label: "Lv.1000", icon: "level5" },
	{ file: "time_3_500h", cat: "time", tier: 3, label: "500 ชั่วโมง", icon: "time4", thai: true },
	{ file: "plant_6_10M", cat: "plant", tier: 6, label: "10,000,000", icon: "plant7" },
	{ file: "fish_5_1M", cat: "fish", tier: 5, label: "1,000,000", icon: "fish6" },
	{ file: "level_5_2000", cat: "level", tier: 5, label: "Lv.2000", icon: "level6" },
	{ file: "time_4_1000h", cat: "time", tier: 4, label: "1,000 ชั่วโมง", icon: "time5", thai: true },
	{ file: "egg_5_200K", cat: "egg", tier: 5, label: "200,000", icon: "egg6" }, // 2026-11-18 เกณฑ์ใหม่แทน egg_6_1M
	{ file: "help_1_50", cat: "help", tier: 1, label: "50 ครั้ง", icon: "help1", thai: true },
	{ file: "help_2_200", cat: "help", tier: 2, label: "200 ครั้ง", icon: "help2", thai: true },
	{ file: "help_3_500", cat: "help", tier: 3, label: "500 ครั้ง", icon: "help3", thai: true },
	{ file: "steal_1_50", cat: "steal", tier: 1, label: "50 ครั้ง", icon: "steal1", thai: true },
	{ file: "steal_2_200", cat: "steal", tier: 2, label: "200 ครั้ง", icon: "steal2", thai: true },
	{ file: "steal_3_500", cat: "steal", tier: 3, label: "500 ครั้ง", icon: "steal3", thai: true },
	{ file: "welcome", cat: "plant", tier: "welcome", label: "ยินดีต้อนรับ", icon: "welcome", thai: true, art: "welcome_art.webp", artX: 36, artY: 34, artSize: 440 },
];

function shot(htmlPath, pngPath, w, h) {
	execFileSync(CHROME, [
		"--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
		`--window-size=${w},${h}`, `--screenshot=${pngPath}`, "file:///" + htmlPath.replace(/\\/g, "/"),
	], { stdio: "ignore" });
}

const SAMPLE = process.env.SAMPLE; // SAMPLE=1 → วาดแค่ 3 ตราตัวอย่างลง samples/<STYLE>_*.png
if (SAMPLE) {
	fs.mkdirSync(path.join(OUT, "samples"), { recursive: true });
	const tmpS = path.join(OUT, "_render.html");
	for (const f of ["plant_1_10", "fish_4_10K", "level_6_2000", "welcome"]) {
		const b = BADGES.find((x) => x.file === f);
		fs.writeFileSync(tmpS, `<!doctype html><html><head><meta charset="utf-8"></head><body style="margin:0;overflow:hidden">${badgeSvg(b)}</body></html>`);
		shot(tmpS, path.join(OUT, "samples", STYLE + "_" + f + ".png"), 512, 512);
	}
	fs.unlinkSync(tmpS); console.log("sample", STYLE); process.exit(0);
}
for (const dir of ["svg", "png"]) fs.mkdirSync(path.join(OUT, dir), { recursive: true });
const tmp = path.join(OUT, "_render.html");
// ONLY=<file> = วาดแค่ตรานั้น ไม่ทำ preview (2026-11-18)
const ONLY = process.env.ONLY;
for (const b of ONLY ? BADGES.filter((x) => x.file === ONLY) : BADGES) {
	const svg = badgeSvg(b);
	fs.writeFileSync(path.join(OUT, "svg", b.file + ".svg"), svg);
	fs.writeFileSync(tmp, `<!doctype html><html><head><meta charset="utf-8"></head><body style="margin:0;overflow:hidden">${svg}</body></html>`);
	shot(tmp, path.join(OUT, "png", b.file + ".png"), 512, 512);
}

if (ONLY) { fs.unlinkSync(tmp); console.log("done", ONLY); process.exit(0); }
// แผ่นตัวอย่าง: แถวบน = ตัดวงกลมแบบ Roblox, แถวล่าง = ขนาดเล็กบนหน้าเกม
const big = BADGES.map((b) => `<img src="png/${b.file}.png" style="width:210px;height:210px;border-radius:50%">`).join("");
const small = BADGES.map((b) => `<img src="png/${b.file}.png" style="width:80px;height:80px;border-radius:50%">`).join("");
fs.writeFileSync(tmp, `<!doctype html><html><body style="margin:0;padding:28px;background:#e3e5e8;overflow:hidden">
	<div style="display:flex;flex-wrap:wrap;gap:24px">${big}</div>
	<div style="display:flex;flex-wrap:wrap;gap:24px;margin-top:28px">${small}</div></body></html>`);
shot(tmp, path.join(OUT, "preview.png"), 2000, 1700);
fs.unlinkSync(tmp);
console.log("done", BADGES.length);
