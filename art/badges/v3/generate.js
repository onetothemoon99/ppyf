// สร้างรูปเหรียญตรา Roblox (512x512) เป็น SVG แล้วเรนเดอร์ PNG ด้วย Chrome headless
// v3 (2026-12-11): กรอบเหรียญกลมแบบ v1 + ขั้น/สีแบบ v2 (ตัดขั้น 10, ขั้นแรกทุกหมวด = ทองแดง) ผู้ใช้สั่ง "สร้างใหม่สีทองแดง"
// ใช้: node art/badges/v3/generate.js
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


// ---------- v3 ไอคอนใหม่ (2026-12-11 ผู้ใช้สั่ง "ให้ต่างกับ v1") ----------
// ซองเมล็ด + ช้อนพรวน (ปลูก 100)
ICONS.v3plant1 = () => {
	let seeds = "";
	[[150, 318], [176, 334], [338, 336], [360, 318], [318, 326]].forEach(([x, y], i) => {
		seeds += `<ellipse cx="${x}" cy="${y}" rx="11" ry="7" transform="rotate(${i * 37} ${x} ${y})" fill="#d9a55a" stroke="${INK}" stroke-width="5"/>`;
	});
	return `${soil()}
		<g transform="rotate(-10 226 214)">
			<path d="M150,112 L156,100 L164,112 L172,100 L180,112 L188,100 L196,112 L204,100 L212,112 L220,100 L228,112 L236,100 L244,112 L252,100 L260,112 L268,100 L276,112 L284,100 L292,112 L300,100 L302,112 L302,318 L150,318Z"
				fill="#fff6dc" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
			<path d="M150,128 H302" stroke="${INK}" stroke-width="6"/>
			<rect x="168" y="146" width="116" height="104" rx="14" fill="url(#sky)" stroke="${INK}" stroke-width="7"/>
			<path d="M168,228 Q226,206 284,228 V236 Q284,250 270,250 H182 Q168,250 168,236Z" fill="#8a5a35"/>
			<path d="M226,232 C226,214 226,204 226,188" stroke="#3f9a3c" stroke-width="8" stroke-linecap="round" fill="none"/>
			<path d="M226,204 C204,200 196,182 200,172 C214,172 226,186 226,204Z" fill="#7fdc62" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
			<path d="M226,196 C246,192 256,174 252,164 C238,164 226,178 226,196Z" fill="#7fdc62" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
			<rect x="168" y="264" width="116" height="34" rx="10" fill="#ff8a4c" stroke="${INK}" stroke-width="6"/>
			<path d="M186,281 H266" stroke="#fff" stroke-width="8" stroke-linecap="round"/>
		</g>
		<g transform="rotate(32 340 220)">
			<rect x="326" y="96" width="28" height="92" rx="13" fill="#c98a4a" stroke="${INK}" stroke-width="8"/>
			<rect x="332" y="186" width="16" height="22" fill="#a9b6c8" stroke="${INK}" stroke-width="6"/>
			<path d="M310,206 H370 L366,262 Q340,312 314,262Z" fill="#cfd8e4" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
			<path d="M340,216 V272" stroke="#ffffff" stroke-width="7" stroke-linecap="round"/>
		</g>
		${seeds}`;
};
// แหตักปลา (ปลา 1,000)
ICONS.v3fish2 = () => {
	let mesh = "";
	for (let x = 100; x <= 420; x += 26) mesh += `<path d="M${x},150 L${x + 120},380" stroke="#ffffffcc" stroke-width="4"/><path d="M${x + 120},150 L${x},380" stroke="#ffffffcc" stroke-width="4"/>`;
	const bag = "M128,176 C130,260 190,346 250,352 C318,346 378,262 382,176Z";
	return `<path d="M352,160 L398,110" stroke="${INK}" stroke-width="30" stroke-linecap="round"/>
		<path d="M352,160 L398,110" stroke="#c98a4a" stroke-width="16" stroke-linecap="round"/>
		<path d="${bag}" fill="#0b4f8a55" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<clipPath id="netbag"><path d="${bag}"/></clipPath>
		<g clip-path="url(#netbag)">
			${fish(206, 268, 0.42, 18, { body: "#ff9a3c", belly: "#ffe1b0", fin: "#e0602a" })}
			${fish(300, 252, 0.44, -16, { body: "#ffcc33", belly: "#fff2ad", fin: "#f28c1e" })}
			${fish(252, 314, 0.38, 4, { body: "#6fc8ff", belly: "#e0f6ff", fin: "#2a8fd6" })}
			${mesh}
		</g>
		<path d="${bag}" fill="none" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<ellipse cx="255" cy="176" rx="128" ry="34" fill="none" stroke="${INK}" stroke-width="24"/>
		<ellipse cx="255" cy="176" rx="128" ry="34" fill="none" stroke="#c98a4a" stroke-width="12"/>`;
};
// ภูเขาปักธง (เลเวล 500)
ICONS.v3level3 = () => `
		<path d="M96,346 L196,196 L276,346Z" fill="#8f9ed8" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M164,244 L196,196 L226,242 L210,234 L196,248 L180,236Z" fill="#fff" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>
		<path d="M150,346 L280,140 L416,346Z" fill="#6e7fc8" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M280,140 L416,346 H330 Z" fill="#5568b4"/>
		<path d="M150,346 L280,140 L416,346Z" fill="none" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M236,210 L280,140 L322,206 L300,196 L282,214 L262,198Z" fill="#fff" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M196,336 Q238,316 224,292 Q212,268 252,256 Q286,246 270,222" fill="none" stroke="#ffe48a" stroke-width="8" stroke-dasharray="14 12" stroke-linecap="round"/>
		<path d="M280,144 V64" stroke="${INK}" stroke-width="12" stroke-linecap="round"/>
		<path d="M284,66 L370,90 L284,116Z" fill="#ff5a6e" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		${star(316, 91, 15, "#ffe14f")}`;
EXTRAS.v3fish2 = () => `${bubble(120, 140, 15)}${bubble(146, 98, 10)}${bubble(404, 300, 12)}`;
EXTRAS.v3level3 = () => `${sparkle(122, 150, 20)}${sparkle(410, 200, 15)}${sparkle(160, 100, 12)}`;
EXTRAS.v3plant1 = () => `${sparkle(120, 150, 18)}${sparkle(410, 120, 14)}`;

// ---- v3 icons part 2 (2026-12-11) ----
const thick = (d, fill, w = 16) => `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w + 14}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${fill}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const basketFront = (top = 236, fill = "#d99a3a") => {
	let weave = "";
	for (let x = 160; x <= 352; x += 32) weave += `<path d="M${x},${top + 26} L${x + (x - 256) * -0.08},${top + 110}" stroke="#a86a2a" stroke-width="7" stroke-linecap="round"/>`;
	return `<path d="M122,${top + 10} H390 L364,${top + 112} Q256,${top + 132} 148,${top + 112}Z" fill="${fill}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		${weave}<path d="M140,${top + 62} Q256,${top + 78} 372,${top + 62}" stroke="#a86a2a" stroke-width="8" fill="none"/>
		<rect x="110" y="${top}" width="292" height="30" rx="14" fill="#e8b45a" stroke="${INK}" stroke-width="9"/>`;
};
const eye = (x, y, r = 9) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${INK}"/><circle cx="${x + r * 0.35}" cy="${y - r * 0.35}" r="${r * 0.35}" fill="#fff"/>`;
const cheek = (x, y) => `<ellipse cx="${x}" cy="${y}" rx="12" ry="7" fill="#ff9db4aa"/>`;
function hen(body, head, gold = false) {
	return `<path d="M150,190 C112,150 118,110 146,104 C150,130 160,144 176,156 C160,120 170,92 196,94 C194,124 200,144 214,160Z" fill="${body}" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<ellipse cx="246" cy="236" rx="112" ry="86" fill="${body}" stroke="${INK}" stroke-width="10"/>
		<circle cx="326" cy="158" r="50" fill="${head}" stroke="${INK}" stroke-width="10"/>
		${gold ? crown(326, 98, 0.7) : `<path d="M300,118 C296,92 318,86 324,108 C326,84 350,84 348,110 C360,96 374,108 360,126Z" fill="#ff4f5e" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>`}
		<path d="M370,150 L404,164 L370,176Z" fill="#ffb02e" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>
		<path d="M366,180 C376,198 368,212 356,206 C348,198 354,186 366,180Z" fill="#ff4f5e" stroke="${INK}" stroke-width="6"/>
		${eye(340, 150, 10)}${cheek(320, 176)}
		<path d="M190,232 C210,202 270,204 290,236 C270,278 214,282 190,232Z" fill="${gold ? "#ffe680" : "#fff6e6"}" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M214,236 Q240,248 268,236 M222,252 Q240,260 260,252" stroke="${INK}" stroke-width="5" fill="none" stroke-linecap="round"/>`;
}

// ---- plant ----
ICONS.v3plant2 = () => {
	const carrot = (x, y, deg) => `<g transform="translate(${x} ${y}) rotate(${deg})">
		${leaf(0, -2, 64, 22, -28)}${leaf(0, -2, 74, 24, 0)}${leaf(0, -2, 64, 22, 28)}
		<path d="M-28,0 Q0,-14 28,0 L6,128 Q0,138 -6,128Z" fill="#ff8a2a" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M-18,30 h14 M6,56 h12 M-12,82 h12" stroke="#c4581a" stroke-width="6" stroke-linecap="round"/>
	</g>`;
	return `${carrot(196, 152, -16)}${carrot(316, 152, 16)}${carrot(256, 128, 0)}${basketFront(236)}`;
};
ICONS.v3plant3 = () => {
	let stalks = "", heads = "";
	for (let i = -3; i <= 3; i++) {
		const a = (i * 11 * Math.PI) / 180, tx = 256 + Math.sin(a) * 196, ty = 300 - Math.cos(a) * 196;
		stalks += `<path d="M${256 + i * 6},346 L${tx.toFixed(1)},${(ty + 40).toFixed(1)}" stroke="${INK}" stroke-width="14" stroke-linecap="round"/><path d="M${256 + i * 6},346 L${tx.toFixed(1)},${(ty + 40).toFixed(1)}" stroke="#e8c04a" stroke-width="6" stroke-linecap="round"/>`;
		const hx = tx.toFixed(1), hy = (ty + 22).toFixed(1), deg = i * 11;
		heads += `<g transform="translate(${hx} ${hy}) rotate(${deg})">
			<ellipse cx="0" cy="0" rx="17" ry="42" fill="#ffd25a" stroke="${INK}" stroke-width="7"/>
			<path d="M-10,-20 L0,-10 L10,-20 M-11,0 L0,10 L11,0 M-10,20 L0,30 L10,20" stroke="#d99a1a" stroke-width="5" fill="none" stroke-linecap="round"/>
			<path d="M0,-42 V-66" stroke="${INK}" stroke-width="4"/>
		</g>`;
	}
	return `${stalks}${heads}
		<rect x="214" y="278" width="84" height="30" rx="10" fill="#ff5a6e" stroke="${INK}" stroke-width="8"/>
		<path d="M256,292 C226,270 206,286 222,302 Z M256,292 C286,270 306,286 290,302Z" fill="#ff5a6e" stroke="${INK}" stroke-width="7" stroke-linejoin="round"/>`;
};
ICONS.v3plant4 = () => `
		<path d="M168,128 H262 V238 H168Z" fill="#ff5a5a" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<rect x="186" y="146" width="58" height="62" rx="8" fill="#bfefff" stroke="${INK}" stroke-width="7"/>
		<path d="M196,160 L214,150" stroke="#fff" stroke-width="7" stroke-linecap="round"/>
		<path d="M150,236 H396 Q404,236 404,246 V300 H150Z" fill="#ff5a5a" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M262,250 H392" stroke="#ffffff88" stroke-width="9" stroke-linecap="round"/>
		<path d="M290,268 h70 M290,284 h70" stroke="#c42f2f" stroke-width="6" stroke-linecap="round"/>
		${thick("M360,236 V176", "#8a95a8", 12)}
		<circle cx="190" cy="294" r="62" fill="#3b3b48" stroke="${INK}" stroke-width="10"/>
		<circle cx="190" cy="294" r="28" fill="#ffd21f" stroke="${INK}" stroke-width="7"/>
		<circle cx="356" cy="314" r="38" fill="#3b3b48" stroke="${INK}" stroke-width="10"/>
		<circle cx="356" cy="314" r="16" fill="#ffd21f" stroke="${INK}" stroke-width="6"/>`;
ICONS.v3plant5 = () => `
		${thick("M256,150 V352", "#b07a4c", 18)}
		${thick("M138,214 H374", "#b07a4c", 16)}
		<path d="M136,214 l-26,-14 M136,214 l-28,4 M136,214 l-22,20 M376,214 l26,-14 M376,214 l28,4 M376,214 l22,20" stroke="#f2c94c" stroke-width="8" stroke-linecap="round"/>
		<path d="M176,198 H336 L314,322 H198Z" fill="#4da3ff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M220,198 L210,322 M292,198 L302,322 M188,250 H324 M196,290 H316" stroke="#2a74c9" stroke-width="7"/>
		<rect x="270" y="250" width="34" height="30" fill="#ff8a4c" stroke="${INK}" stroke-width="6" transform="rotate(8 287 265)"/>
		<path d="M198,322 l-6,22 M226,322 l0,24 M256,322 l4,22 M286,322 l2,24 M314,322 l8,20" stroke="#f2c94c" stroke-width="8" stroke-linecap="round"/>
		<circle cx="256" cy="150" r="52" fill="#f0d39a" stroke="${INK}" stroke-width="10"/>
		<path d="M226,140 l14,14 M240,140 l-14,14 M272,140 l14,14 M286,140 l-14,14" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>
		<path d="M230,172 Q256,192 282,172" fill="none" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>
		<path d="M238,178 l-2,10 M256,184 v10 M274,178 l2,10" stroke="${INK}" stroke-width="4" stroke-linecap="round"/>
		${cheek(222, 168)}${cheek(290, 168)}
		${crown(256, 90, 0.9)}`;
ICONS.v3plant6 = () => `
		<path d="M146,330 V200 L256,112 L366,200 V330Z" fill="url(#gold)" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M128,212 L256,104 L384,212" fill="none" stroke="${INK}" stroke-width="30" stroke-linecap="round" stroke-linejoin="round"/>
		<path d="M128,212 L256,104 L384,212" fill="none" stroke="#ff5a6e" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>
		<circle cx="256" cy="176" r="22" fill="#fff6c4" stroke="${INK}" stroke-width="7"/>
		<rect x="206" y="222" width="100" height="108" fill="#e0940f" stroke="${INK}" stroke-width="8"/>
		<path d="M206,222 L306,330 M306,222 L206,330" stroke="#fff3a8" stroke-width="9"/>
		<circle cx="160" cy="322" r="34" fill="#ff9a2a" stroke="${INK}" stroke-width="8"/><path d="M160,290 v66 M142,296 q-8,26 0,52 M178,296 q8,26 0,52" stroke="#d8701a" stroke-width="5" fill="none"/>
		<path d="M150,290 q6,-16 18,-14" stroke="#3f9a3c" stroke-width="8" fill="none" stroke-linecap="round"/>
		<g transform="rotate(-24 344 316)"><ellipse cx="344" cy="316" rx="22" ry="44" fill="#ffd84f" stroke="${INK}" stroke-width="8"/>
			<path d="M332,290 h24 M330,306 h28 M330,322 h28 M332,338 h24" stroke="#e0a01a" stroke-width="4"/>
			<path d="M344,358 C320,350 316,330 322,316 M344,358 C368,350 372,330 366,316" fill="#7fdc62" stroke="${INK}" stroke-width="6"/></g>
		<circle cx="216" cy="342" r="20" fill="#ff4f5e" stroke="${INK}" stroke-width="7"/><circle cx="296" cy="344" r="20" fill="#ff4f5e" stroke="${INK}" stroke-width="7"/>
		<circle cx="256" cy="336" r="22" fill="#7fdc62" stroke="${INK}" stroke-width="7"/>`;

// ---- fish ----
ICONS.v3fish1 = () => `
		<ellipse cx="300" cy="312" rx="86" ry="20" fill="none" stroke="#ffffffaa" stroke-width="6"/>
		<ellipse cx="300" cy="312" rx="50" ry="11" fill="none" stroke="#ffffffcc" stroke-width="6"/>
		<path d="M378,96 Q340,180 300,280" fill="none" stroke="#ffffff" stroke-width="4"/>
		${thick("M128,360 L378,96", "#c98a4a", 12)}
		${thick("M128,360 L172,314", "#3b3b48", 16)}
		<circle cx="186" cy="304" r="24" fill="#cfd8e4" stroke="${INK}" stroke-width="8"/><circle cx="186" cy="304" r="8" fill="${INK}"/>
		<path d="M268,282 A34,34 0 0 1 334,282Z" fill="#ff4f5e" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M268,282 A34,34 0 0 0 334,282Z" fill="#ffffff" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M301,248 V232" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>`;
ICONS.v3fish3 = () => `
		${thick("M262,250 V96", "#c98a4a", 12)}
		<path d="M268,104 L352,190 H268Z" fill="#fff6e6" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M256,112 L180,200 H256Z" fill="#ffe0a0" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<rect x="186" y="206" width="90" height="56" rx="8" fill="#ffffff" stroke="${INK}" stroke-width="8"/>
		<circle cx="212" cy="232" r="12" fill="#bfefff" stroke="${INK}" stroke-width="5"/><circle cx="250" cy="232" r="12" fill="#bfefff" stroke="${INK}" stroke-width="5"/>
		<path d="M112,258 H404 L366,338 Q256,354 152,338Z" fill="#ff7a4c" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M126,286 H392" stroke="#ffffff" stroke-width="12"/>
		<circle cx="330" cy="304" r="18" fill="none" stroke="${INK}" stroke-width="16"/><circle cx="330" cy="304" r="18" fill="none" stroke="#ff4f5e" stroke-width="8" stroke-dasharray="14 14"/>
		<path d="M96,352 Q126,330 156,352 T216,352 T276,352 T336,352 T396,352 T420,352" fill="none" stroke="#ffffff" stroke-width="10" stroke-linecap="round"/>`;
ICONS.v3fish4 = () => {
	const legs = ["M176,262 C150,300 120,300 128,330 C136,350 160,340 156,322", "M206,276 C196,320 180,346 204,356", "M240,282 C238,330 230,348 252,356", "M272,282 C276,330 284,348 262,358", "M306,276 C318,320 334,346 310,356", "M336,262 C362,300 392,300 384,330 C376,350 352,340 356,322"];
	return `${legs.map((d) => thick(d, "#b57bff", 22)).join("")}
		<path d="M150,262 C130,150 190,92 256,92 C322,92 382,150 362,262 C330,292 182,292 150,262Z" fill="#b57bff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<ellipse cx="216" cy="140" rx="26" ry="16" fill="#e2c8ff" transform="rotate(-24 216 140)"/>
		<circle cx="160" cy="230" r="9" fill="#e2c8ff"/><circle cx="352" cy="226" r="11" fill="#e2c8ff"/>
		<ellipse cx="220" cy="210" rx="20" ry="24" fill="#fff" stroke="${INK}" stroke-width="7"/>${eye(224, 212, 11)}
		<ellipse cx="292" cy="210" rx="20" ry="24" fill="#fff" stroke="${INK}" stroke-width="7"/>${eye(296, 212, 11)}
		${cheek(196, 244)}${cheek(316, 244)}
		<path d="M244,246 Q256,258 268,246" fill="none" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>`;
};
ICONS.v3fish5 = () => `
		${fish(250, 240, 1.0, -10, { body: "#ffd84f", belly: "#fff3b0", fin: "#ff7a2a" })}
		<path d="M200,212 a18,14 0 0 1 36,0 M236,206 a18,14 0 0 1 36,0 M218,240 a18,14 0 0 1 36,0 M182,238 a18,14 0 0 1 36,0" fill="none" stroke="#e0940f" stroke-width="6"/>
		<path d="M380,244 C420,252 428,288 404,308" fill="none" stroke="${INK}" stroke-width="12" stroke-linecap="round"/>
		<path d="M380,244 C420,252 428,288 404,308" fill="none" stroke="#ffb02e" stroke-width="5" stroke-linecap="round"/>
		<path d="M372,256 C392,286 380,312 356,320" fill="none" stroke="${INK}" stroke-width="12" stroke-linecap="round"/>
		<path d="M372,256 C392,286 380,312 356,320" fill="none" stroke="#ffb02e" stroke-width="5" stroke-linecap="round"/>
		${crown(282, 116, 0.85)}`;

// ---- egg ----
ICONS.v3egg1 = () => `
		<circle cx="256" cy="214" r="74" fill="#ffe14f" stroke="${INK}" stroke-width="10"/>
		<path d="M176,232 C150,228 146,256 172,262" fill="#ffd21f" stroke="${INK}" stroke-width="8"/>
		<path d="M336,232 C362,228 366,256 340,262" fill="#ffd21f" stroke="${INK}" stroke-width="8"/>
		${eye(230, 202, 11)}${eye(282, 202, 11)}${cheek(212, 228)}${cheek(300, 228)}
		<path d="M244,220 L268,220 L256,238Z" fill="#ff9a2a" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>
		<path d="M256,140 C250,124 262,118 266,128" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round"/>
		<g transform="rotate(-16 256 120)"><path d="M206,138 C206,98 230,80 256,80 C282,80 306,98 306,138 L290,126 L274,140 L256,124 L238,140 L222,126Z" fill="#fff7e6" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/></g>
		<path d="M150,262 L174,284 L198,262 L222,284 L246,262 L270,284 L294,262 L318,284 L342,262 L362,276 C370,330 320,356 256,356 C192,356 142,330 150,262Z" fill="#fff7e6" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M178,300 C184,324 200,336 220,340" stroke="#ffffffcc" stroke-width="10" fill="none" stroke-linecap="round"/>`;
ICONS.v3egg2 = () => `${hen("#ffffff", "#ffffff")}${nest(318)}`;
ICONS.v3egg3 = () => `
		${thick("M136,250 C136,110 376,110 376,250", "#e8b45a", 16)}
		${egg(198, 206, 40, "#fff7e6")}${egg(314, 206, 40, "#f6d6b0")}${egg(256, 186, 44, "#fff7e6")}
		${egg(222, 232, 36, "#f6d6b0", "#ffffffcc", -14)}${egg(292, 232, 36, "#fff7e6", "#ffffffcc", 14)}
		${basketFront(240)}`;
ICONS.v3egg4 = () => `
		<path d="M140,206 H372 V340 H140Z" fill="url(#barn)" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M160,206 V340 M190,206 V340 M322,206 V340 M352,206 V340" stroke="#c65a36" stroke-width="5"/>
		<path d="M118,214 L256,108 L394,214Z" fill="#ff5a6e" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M150,190 L256,126 L362,190" fill="none" stroke="#ffffff66" stroke-width="9" stroke-linecap="round"/>
		<path d="M212,340 V272 A44,44 0 0 1 300,272 V340Z" fill="#5a3a24" stroke="${INK}" stroke-width="9"/>
		<circle cx="256" cy="290" r="30" fill="#ffe14f" stroke="${INK}" stroke-width="8"/>${eye(246, 284, 7)}${eye(268, 284, 7)}
		<path d="M250,296 L262,296 L256,306Z" fill="#ff9a2a" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>
		${egg(168, 322, 18, "#fff7e6")}${egg(346, 322, 18, "#f6d6b0")}
		<path d="M226,342 L170,372" stroke="${INK}" stroke-width="0"/>`;
ICONS.v3egg5 = () => `${hen("url(#gold)", "url(#gold)", true)}${nest(318)}`;

// ---- level ----
ICONS.v3level1 = () => `
		<path d="M196,70 L236,200 L272,190 L236,70Z" fill="#4da3ff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M316,70 L276,200 L240,190 L276,70Z" fill="#ff5a6e" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<circle cx="256" cy="262" r="86" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>
		<circle cx="256" cy="262" r="62" fill="none" stroke="#b8730a" stroke-width="6"/>
		${bigStar(256, 264, 46, "#fff3a8")}`;
ICONS.v3level2 = () => `<g transform="rotate(38 256 222)">
		<path d="M226,300 Q256,380 286,300Z" fill="#ffb02e" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M240,300 Q256,346 272,300Z" fill="#ffe14f"/>
		<path d="M212,232 L170,300 L214,290Z M300,232 L342,300 L298,290Z" fill="#ff5a6e" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M256,76 C318,120 318,240 296,300 H216 C194,240 194,120 256,76Z" fill="#ffffff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M256,76 C282,94 296,116 302,140 H210 C216,116 230,94 256,76Z" fill="#ff5a6e" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<circle cx="256" cy="196" r="30" fill="#7fd3ff" stroke="${INK}" stroke-width="9"/><circle cx="246" cy="186" r="9" fill="#fff"/>
		<path d="M256,300 V276" stroke="${INK}" stroke-width="8"/>
	</g>`;
ICONS.v3level4 = () => {
	const tower = (x, roof) => `<rect x="${x - 36}" y="170" width="72" height="170" fill="#cfd6e8" stroke="${INK}" stroke-width="9"/>
		<path d="M${x - 48},176 L${x},86 L${x + 48},176Z" fill="${roof}" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<rect x="${x - 12}" y="208" width="24" height="34" rx="12" fill="#3b3b48"/>
		${thick(`M${x},90 V58`, INK, 2)}<path d="M${x + 2},58 L${x + 34},68 L${x + 2},78Z" fill="#ffe14f" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>`;
	return `${tower(160, "#ff7ad9")}${tower(352, "#4da3ff")}
		<path d="M196,200 V176 H222 V196 H244 V176 H268 V196 H290 V176 H316 V200 V340 H196Z" fill="#e2e8f4" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M226,340 V282 A30,30 0 0 1 286,282 V340Z" fill="#8a5a35" stroke="${INK}" stroke-width="8"/>
		<path d="M226,300 H286 M226,320 H286" stroke="#5a3a24" stroke-width="5"/>
		${heart(256, 236, 18, "#ff5a6e")}`;
};
ICONS.v3level5 = () => `
		<ellipse cx="256" cy="248" rx="160" ry="40" transform="rotate(-14 256 248)" fill="none" stroke="${INK}" stroke-width="28"/>
		<ellipse cx="256" cy="248" rx="160" ry="40" transform="rotate(-14 256 248)" fill="none" stroke="#ffe14f" stroke-width="14"/>
		<circle cx="256" cy="240" r="92" fill="#ff9a6a" stroke="${INK}" stroke-width="10"/>
		<path d="M172,206 Q256,226 340,200 M166,252 Q256,270 344,246" stroke="#ff6a6a" stroke-width="12" fill="none" stroke-linecap="round"/>
		<ellipse cx="216" cy="196" rx="20" ry="12" fill="#ffd2b8" transform="rotate(-30 216 196)"/>
		<clipPath id="ringfront"><rect x="80" y="244" width="360" height="120"/></clipPath>
		<g clip-path="url(#ringfront)"><ellipse cx="256" cy="248" rx="160" ry="40" transform="rotate(-14 256 248)" fill="none" stroke="${INK}" stroke-width="28"/>
		<ellipse cx="256" cy="248" rx="160" ry="40" transform="rotate(-14 256 248)" fill="none" stroke="#ffe14f" stroke-width="14"/></g>
		${crown(256, 124, 1)}`;

// ---- time ----
ICONS.v3time1 = () => `
		<path d="M226,150 C206,126 240,112 222,88 M266,150 C246,126 280,112 262,88 M306,150 C286,126 320,112 302,88" fill="none" stroke="#ffffffcc" stroke-width="9" stroke-linecap="round"/>
		${thick("M330,214 C392,210 394,300 324,300", "#ff8fb0", 18)}
		<path d="M168,176 H340 L326,326 Q254,350 182,326Z" fill="#ff8fb0" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<ellipse cx="254" cy="178" rx="86" ry="22" fill="#8a4f2a" stroke="${INK}" stroke-width="9"/>
		<rect x="214" y="160" width="28" height="24" rx="7" fill="#fff" stroke="${INK}" stroke-width="5" transform="rotate(-12 228 172)"/>
		<rect x="258" y="164" width="28" height="24" rx="7" fill="#ffe0ec" stroke="${INK}" stroke-width="5" transform="rotate(10 272 176)"/>
		${heart(254, 264, 22, "#ffffff")}`;
ICONS.v3time2 = () => {
	let grid = "";
	for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) grid += `<rect x="${170 + c * 46}" y="${206 + r * 42}" width="32" height="28" rx="6" fill="${r === 1 && c === 2 ? "#fff" : "#e8eef8"}" stroke="#b8c4d8" stroke-width="4"/>`;
	return `<rect x="146" y="120" width="220" height="226" rx="22" fill="#ffffff" stroke="${INK}" stroke-width="10"/>
		<path d="M146,180 V142 Q146,120 168,120 H344 Q366,120 366,142 V180Z" fill="#ff5a6e" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		${thick("M200,104 V140", "#cfd8e4", 10)}${thick("M312,104 V140", "#cfd8e4", 10)}
		${grid}
		<circle cx="278" cy="262" r="30" fill="none" stroke="#ff5a6e" stroke-width="8"/>
		<path d="M262,262 L274,276 L298,246" fill="none" stroke="#3fbf5a" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>`;
};
ICONS.v3time3 = () => {
	const tree = (x) => `${thick(`M${x},350 V170`, "#9a6235", 20)}
		<circle cx="${x - 34}" cy="150" r="44" fill="#58c04e" stroke="${INK}" stroke-width="9"/><circle cx="${x + 34}" cy="150" r="44" fill="#58c04e" stroke="${INK}" stroke-width="9"/>
		<circle cx="${x}" cy="118" r="50" fill="#7fdc62" stroke="${INK}" stroke-width="9"/>`;
	return `${tree(142)}${tree(370)}
		<path d="M150,224 Q256,330 362,224" fill="none" stroke="${INK}" stroke-width="5"/>
		<path d="M152,224 Q256,356 360,224 Q256,300 152,224Z" fill="#ffd84f" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/>
		<path d="M190,252 Q256,320 322,252" fill="none" stroke="#ff7a8a" stroke-width="10"/>
		<path d="M172,236 Q256,300 340,236" fill="none" stroke="#4da3ff" stroke-width="8"/>
		<ellipse cx="206" cy="262" rx="26" ry="15" fill="#fff" stroke="${INK}" stroke-width="6" transform="rotate(30 206 262)"/>
		<path d="M290,96 q10,-12 20,0 q10,-12 20,0 M320,70 q8,-9 16,0 q8,-9 16,0" fill="none" stroke="#ffffffcc" stroke-width="5" stroke-linecap="round"/>`;
};
ICONS.v3time4 = () => {
	let ticks = "";
	for (let i = 0; i < 12; i++) ticks += `<path transform="rotate(${i * 30} 256 238)" d="M256,${i % 3 ? 160 : 156} V${i % 3 ? 172 : 180}" stroke="${INK}" stroke-width="${i % 3 ? 6 : 10}" stroke-linecap="round"/>`;
	return `<path d="M170,238 C110,260 112,330 150,350" fill="none" stroke="${INK}" stroke-width="14" stroke-dasharray="16 8" stroke-linecap="round"/>
		<path d="M170,238 C110,260 112,330 150,350" fill="none" stroke="#ffd84f" stroke-width="6" stroke-dasharray="16 8" stroke-linecap="round"/>
		<circle cx="256" cy="108" r="22" fill="none" stroke="${INK}" stroke-width="18"/><circle cx="256" cy="108" r="22" fill="none" stroke="#ffc62e" stroke-width="8"/>
		<rect x="238" y="122" width="36" height="22" rx="6" fill="url(#gold)" stroke="${INK}" stroke-width="7"/>
		<circle cx="256" cy="238" r="100" fill="url(#gold)" stroke="${INK}" stroke-width="10"/>
		<circle cx="256" cy="238" r="80" fill="#fffbe8" stroke="${INK}" stroke-width="7"/>
		${ticks}
		<path d="M256,238 L256,182 M256,238 L296,258" stroke="${INK}" stroke-width="10" stroke-linecap="round"/>
		<circle cx="256" cy="238" r="10" fill="#ff5a6e" stroke="${INK}" stroke-width="5"/>`;
};

// ---- help ----
ICONS.v3help1 = () => `
		<path d="M256,92 Q332,190 316,238 Q300,282 256,282 Q212,282 196,238 Q180,190 256,92Z" fill="#6fd0ff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M222,214 Q216,244 236,262" fill="none" stroke="#ffffffcc" stroke-width="11" stroke-linecap="round"/>
		${heart(266, 226, 24, "#ff8fb0")}
		<path d="M120,236 C120,320 186,352 256,352 C326,352 392,320 392,236 C362,268 316,290 256,290 C196,290 150,268 120,236Z" fill="#ffd2a8" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M256,294 V350 M150,286 Q168,300 186,300 M362,286 Q344,300 326,300 M140,306 Q160,322 180,326 M372,306 Q352,322 332,326" stroke="#d9946a" stroke-width="7" fill="none" stroke-linecap="round"/>
		<ellipse cx="128" cy="234" rx="20" ry="30" transform="rotate(-30 128 234)" fill="#ffd2a8" stroke="${INK}" stroke-width="9"/><ellipse cx="384" cy="234" rx="20" ry="30" transform="rotate(30 384 234)" fill="#ffd2a8" stroke="${INK}" stroke-width="9"/>`;
ICONS.v3help2 = () => `
		${drop(196, 264, 14)}${drop(256, 290, 14)}${drop(316, 264, 14)}${drop(226, 312, 10)}${drop(290, 318, 10)}
		<path d="M150,214 C110,214 110,160 150,156 C150,110 210,96 232,128 C252,86 330,92 334,140 C384,134 396,210 352,214Z" fill="#ffffff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		${eye(224, 176, 9)}${eye(290, 176, 9)}${cheek(206, 196)}${cheek(308, 196)}
		<path d="M244,190 Q256,202 268,190" fill="none" stroke="${INK}" stroke-width="6" stroke-linecap="round"/>
		${stem("M256,352 C256,340 256,334 256,326")}`;
ICONS.v3help3 = () => {
	const cols = ["#ff5a6e", "#ffb02e", "#ffe94f", "#6fd05a", "#4db8ff", "#a05cff"];
	let bow = `<path d="M106,300 A150,150 0 0 1 406,300" fill="none" stroke="${INK}" stroke-width="10"/><path d="M190,300 A66,66 0 0 1 322,300" fill="none" stroke="${INK}" stroke-width="10"/>`;
	cols.forEach((c, i) => { const r = 141 - i * 14; bow += `<path d="M${256 - r},300 A${r},${r} 0 0 1 ${256 + r},300" fill="none" stroke="${c}" stroke-width="15"/>`; });
	const flower = (x, y, c) => `${stem(`M${x},352 V${y + 10}`)}${[0, 72, 144, 216, 288].map((a) => `<circle cx="${x + 18 * Math.cos((a * Math.PI) / 180)}" cy="${y + 18 * Math.sin((a * Math.PI) / 180)}" r="15" fill="${c}" stroke="${INK}" stroke-width="6"/>`).join("")}<circle cx="${x}" cy="${y}" r="12" fill="#ffe14f" stroke="${INK}" stroke-width="6"/>`;
	return `${bow}${flower(188, 274, "#ff8fb0")}${flower(256, 250, "#ffffff")}${flower(324, 278, "#b57bff")}
		<path d="M140,352 Q256,322 372,352" fill="#58c04e" stroke="${INK}" stroke-width="9"/>`;
};

// ---- steal ----
ICONS.v3steal1 = () => {
	const step = (x, y, deg) => `<g transform="translate(${x} ${y}) rotate(${deg})" fill="#ffe48a" stroke="${INK}" stroke-width="5"><ellipse cx="0" cy="-6" rx="14" ry="19"/><ellipse cx="0" cy="24" rx="10" ry="9"/><circle cx="-10" cy="-32" r="5"/><circle cx="-1" cy="-36" r="5"/><circle cx="8" cy="-34" r="4.5"/><circle cx="15" cy="-28" r="4"/></g>`;
	return `${step(138, 336, 38)}${step(186, 322, 38)}${step(194, 262, 38)}${step(242, 250, 38)}${step(250, 190, 38)}
		${mango(336, 150, 1.35, 16)}${thiefMask(344, 300, 0.75)}`;
};
ICONS.v3steal2 = () => `
		${mango(222, 132, 0.9, -24)}${mango(290, 124, 0.95, 18)}${mango(256, 110, 0.85, 0)}
		<path d="M196,170 C130,200 120,320 176,346 Q256,368 336,346 C392,320 382,200 316,170Z" fill="#b8865a" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>
		<path d="M188,172 Q256,196 324,172 L316,156 Q256,176 196,156Z" fill="#8a5a35" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M170,240 q10,30 0,60 M346,240 q-10,30 0,60" stroke="#8a5a35" stroke-width="6" fill="none"/>
		${thiefMask(256, 262, 1.05)}`;
ICONS.v3steal3 = () => `
		<path d="M150,214 Q150,128 256,128 Q362,128 362,214Z" fill="#9a6235" stroke="${INK}" stroke-width="10" stroke-linejoin="round" transform="rotate(-14 150 214)"/>
		${mango(206, 200, 0.9, -20)}${mango(256, 184, 1.0, 8)}${mango(306, 202, 0.9, 24)}${mango(232, 220, 0.8, 30)}${mango(282, 222, 0.8, -14)}
		<rect x="136" y="220" width="240" height="124" rx="12" fill="#b07a4c" stroke="${INK}" stroke-width="10"/>
		<path d="M136,262 H376" stroke="${INK}" stroke-width="6"/>
		<rect x="176" y="220" width="26" height="124" fill="url(#gold)" stroke="${INK}" stroke-width="6"/>
		<rect x="310" y="220" width="26" height="124" fill="url(#gold)" stroke="${INK}" stroke-width="6"/>
		<rect x="236" y="246" width="40" height="44" rx="8" fill="url(#gold)" stroke="${INK}" stroke-width="7"/>
		<circle cx="256" cy="264" r="7" fill="${INK}"/><path d="M256,268 V280" stroke="${INK}" stroke-width="6"/>
		${thiefMask(256, 312, 0.7)}`;

// ---- extras (sparkles / bubbles) ----
Object.assign(EXTRAS, {
	v3plant2: () => `${sparkle(116, 150, 18)}${sparkle(404, 140, 15)}`,
	v3plant3: () => `${sparkle(112, 200, 18)}${sparkle(404, 190, 16)}`,
	v3plant4: () => `${sparkle(112, 140, 18)}${sparkle(400, 130, 16)}`,
	v3plant5: () => `${sparkle(112, 120, 20)}${sparkle(404, 120, 18)}${sparkle(410, 290, 13)}`,
	v3plant6: () => `${sparkle(110, 140, 22)}${sparkle(406, 130, 18)}${sparkle(414, 260, 14)}${sparkle(100, 250, 13)}`,
	v3fish1: () => `${bubble(150, 130, 15)}${bubble(120, 180, 10)}`,
	v3fish3: () => `${bubble(380, 120, 13)}${bubble(130, 150, 11)}`,
	v3fish4: () => `${bubble(120, 140, 15)}${bubble(396, 120, 12)}${bubble(410, 170, 8)}`,
	v3fish5: () => `${bubble(116, 150, 14)}${sparkle(130, 320, 15)}${sparkle(404, 120, 16)}`,
	v3egg1: () => `${sparkle(130, 150, 20)}${sparkle(390, 140, 16)}`,
	v3egg3: () => `${sparkle(120, 140, 18)}${sparkle(400, 140, 16)}`,
	v3egg5: () => `${sparkle(118, 120, 22)}${sparkle(410, 230, 16)}${sparkle(112, 300, 13)}`,
	v3level1: () => `${sparkle(126, 200, 20)}${sparkle(394, 230, 16)}`,
	v3level2: () => `${sparkle(126, 150, 20)}${sparkle(130, 300, 13)}${sparkle(404, 250, 15)}`,
	v3level4: () => `${sparkle(112, 110, 18)}${sparkle(410, 120, 16)}`,
	v3level5: () => `${sparkle(108, 140, 20)}${sparkle(406, 120, 16)}${sparkle(400, 330, 13)}${sparkle(116, 320, 12)}`,
	v3time1: () => `${sparkle(122, 160, 16, "#fffbe0")}${sparkle(400, 140, 14, "#fffbe0")}`,
	v3time2: () => `${sparkle(112, 160, 16, "#fffbe0")}${sparkle(404, 300, 14, "#fffbe0")}`,
	v3time4: () => `${sparkle(112, 150, 18, "#fffbe0")}${sparkle(404, 160, 16, "#fffbe0")}${heart(400, 300, 13, "#ff9db4")}`,
	v3help1: () => `${sparkle(130, 140, 18)}${sparkle(390, 140, 15)}`,
	v3help3: () => `${sparkle(256, 110, 16)}${sparkle(120, 330, 12)}`,
	v3steal1: () => `${sparkle(404, 110, 14)}${sparkle(130, 150, 12)}`,
	v3steal2: () => `${sparkle(404, 150, 16)}${sparkle(114, 160, 13)}`,
	v3steal3: () => `${sparkle(404, 140, 18)}${sparkle(112, 160, 15)}${sparkle(418, 300, 12)}`,
});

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

function studs() {
	let out = "";
	for (let i = 0; i < 28; i++) {
		const deg = i * (360 / 28);
		// ด้านบนเว้นให้ดาว ด้านล่างเว้นให้ริบบิ้น
		if (deg < 44 || deg > 316 || (deg > 118 && deg < 242)) continue;
		const a = ((deg - 90) * Math.PI) / 180;
		out += `<circle cx="${(256 + 232 * Math.cos(a)).toFixed(1)}" cy="${(256 + 232 * Math.sin(a)).toFixed(1)}" r="7" fill="#ffffffaa" stroke="#00000033" stroke-width="2"/>`;
	}
	return out;
}

function rankStars(tier) {
	if (TIERS[tier].hearts) {
		return heart(198, 46, 19, "#ff5f8f") + heart(256, 35, 23, "#ff5f8f") + heart(314, 46, 19, "#ff5f8f");
	}
	const n = TIERS[tier].stars;
	const gap = n >= 7 ? 14 : 17; // องศาระหว่างดาว (7 ดวงต้องชิดกว่า ไม่งั้นทับหมุด)
	let out = "";
	for (let i = 0; i < n; i++) {
		const deg = (i - (n - 1) / 2) * gap;
		const a = ((deg - 90) * Math.PI) / 180;
		out += star(256 + 231 * Math.cos(a), 256 + 231 * Math.sin(a), 24, "#fff3a0");
	}
	return out;
}

function ribbon(label, t, thai) {
	const size = thai ? 46 : label.length >= 10 ? 35 : label.length >= 9 ? 40 : label.length >= 7 ? 50 : label.length >= 4 ? 58 : 66;
	const family = thai ? "'Leelawadee UI','Leelawadee',sans-serif" : FONT;
	return `<g>
		<path d="M150,384 L84,384 L104,412 L84,440 L150,440Z" fill="${t.dark}" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<path d="M362,384 L428,384 L408,412 L428,440 L362,440Z" fill="${t.dark}" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>
		<rect x="122" y="372" width="268" height="76" rx="20" fill="${t.ribbon}" stroke="${INK}" stroke-width="8"/>
		<rect x="134" y="381" width="244" height="16" rx="8" fill="#ffffff44"/>
		<text x="256" y="${thai ? 427 : 434}" text-anchor="middle" font-family="${family}" font-size="${size}" font-weight="900"
			fill="#fff" stroke="${INK}" stroke-width="11" stroke-linejoin="round" paint-order="stroke">${label}</text>
	</g>`;
}

function badgeSvg(b) {
	const t = TIERS[b.tier];
	return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
	<defs>
		<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1">${t.rainbow ? RAINBOW + "</linearGradient><linearGradient id=\"rimOff\">" : ""}
			<stop offset="0" stop-color="${t.light}"/><stop offset=".3" stop-color="${t.mid}"/>
			<stop offset=".55" stop-color="${t.light}"/><stop offset=".8" stop-color="${t.mid}"/>
			<stop offset="1" stop-color="${t.dark}"/>
		</linearGradient>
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
		<clipPath id="disc"><circle cx="256" cy="256" r="206"/></clipPath>
		<clipPath id="globe"><circle cx="256" cy="240" r="105"/></clipPath>
		<filter id="sticker" x="-20%" y="-20%" width="140%" height="140%">
			<feMorphology in="SourceAlpha" operator="dilate" radius="7" result="fat"/>
			<feFlood flood-color="#ffffff"/><feComposite in2="fat" operator="in" result="edge"/>
			<feOffset in="fat" dy="7" result="low"/><feFlood flood-color="#00000055"/><feComposite in2="low" operator="in" result="shadow"/>
			<feMerge><feMergeNode in="shadow"/><feMergeNode in="edge"/><feMergeNode in="SourceGraphic"/></feMerge>
		</filter>
	</defs>
	<rect width="512" height="512" fill="${t.mid}"/>
	<circle cx="256" cy="256" r="256" fill="url(#rim)"/>
	${studs()}
	<circle cx="256" cy="256" r="212" fill="${t.dark}" stroke="${INK}" stroke-width="6"/>
	${b.art ? artImage(b) : background(b.cat)}
	<circle cx="256" cy="256" r="206" fill="none" stroke="#ffffff66" stroke-width="5"/>
	${!b.art && BEHIND[b.icon] ? BEHIND[b.icon]() : ""}
	${b.art ? "" : `<g filter="url(#sticker)">${ICONS[b.icon]()}</g>`}
	${!b.art && EXTRAS[b.icon] ? EXTRAS[b.icon]() : ""}
	${rankStars(b.tier)}
	${ribbon(b.label, t, b.thai)}
</svg>`;
}

// ---------- รายการตรา ----------
const BADGES = [
	{ file: "plant_1_100", cat: "plant", tier: 1, label: "100", icon: "v3plant1" },
	{ file: "plant_2_1K", cat: "plant", tier: 2, label: "1,000", icon: "v3plant2" },
	{ file: "plant_3_10K", cat: "plant", tier: 3, label: "10,000", icon: "v3plant3" },
	{ file: "fish_1_100", cat: "fish", tier: 1, label: "100", icon: "v3fish1" },
	{ file: "fish_2_1K", cat: "fish", tier: 2, label: "1,000", icon: "v3fish2" },
	{ file: "egg_1_100", cat: "egg", tier: 1, label: "100", icon: "v3egg1" },
	{ file: "egg_2_1K", cat: "egg", tier: 2, label: "1,000", icon: "v3egg2" },
	{ file: "level_1_50", cat: "level", tier: 1, label: "Lv.50", icon: "v3level1" },
	{ file: "level_2_100", cat: "level", tier: 2, label: "Lv.100", icon: "v3level2" },
	{ file: "time_1_50h", cat: "time", tier: 1, label: "50 ชั่วโมง", icon: "v3time1", thai: true },
	{ file: "plant_4_100K", cat: "plant", tier: 4, label: "100,000", icon: "v3plant4" },
	{ file: "fish_3_10K", cat: "fish", tier: 3, label: "10,000", icon: "v3fish3" },
	{ file: "egg_3_10K", cat: "egg", tier: 3, label: "10,000", icon: "v3egg3" },
	{ file: "level_3_500", cat: "level", tier: 3, label: "Lv.500", icon: "v3level3" },
	{ file: "time_2_100h", cat: "time", tier: 2, label: "100 ชั่วโมง", icon: "v3time2", thai: true },
	{ file: "plant_5_1M", cat: "plant", tier: 5, label: "1,000,000", icon: "v3plant5" },
	{ file: "fish_4_100K", cat: "fish", tier: 4, label: "100,000", icon: "v3fish4" },
	{ file: "egg_4_100K", cat: "egg", tier: 4, label: "100,000", icon: "v3egg4" },
	{ file: "level_4_1000", cat: "level", tier: 4, label: "Lv.1000", icon: "v3level4" },
	{ file: "time_3_500h", cat: "time", tier: 3, label: "500 ชั่วโมง", icon: "v3time3", thai: true },
	{ file: "plant_6_10M", cat: "plant", tier: 6, label: "10,000,000", icon: "v3plant6" },
	{ file: "fish_5_1M", cat: "fish", tier: 5, label: "1,000,000", icon: "v3fish5" },
	{ file: "level_5_2000", cat: "level", tier: 5, label: "Lv.2000", icon: "v3level5" },
	{ file: "time_4_1000h", cat: "time", tier: 4, label: "1,000 ชั่วโมง", icon: "v3time4", thai: true },
	{ file: "egg_5_200K", cat: "egg", tier: 5, label: "200,000", icon: "v3egg5" }, // 2026-11-18 เกณฑ์ใหม่แทน egg_6_1M
	{ file: "help_1_50", cat: "help", tier: 1, label: "50 ครั้ง", icon: "v3help1", thai: true },
	{ file: "help_2_200", cat: "help", tier: 2, label: "200 ครั้ง", icon: "v3help2", thai: true },
	{ file: "help_3_500", cat: "help", tier: 3, label: "500 ครั้ง", icon: "v3help3", thai: true },
	{ file: "steal_1_50", cat: "steal", tier: 1, label: "50 ครั้ง", icon: "v3steal1", thai: true },
	{ file: "steal_2_200", cat: "steal", tier: 2, label: "200 ครั้ง", icon: "v3steal2", thai: true },
	{ file: "steal_3_500", cat: "steal", tier: 3, label: "500 ครั้ง", icon: "v3steal3", thai: true },
	{ file: "welcome", cat: "plant", tier: "welcome", label: "ยินดีต้อนรับ", icon: "welcome", thai: true, art: "welcome_art_dailyfarm.webp", artX: 28, artY: 44, artSize: 456 }, // 2026-12-11 ผู้ใช้ส่งรูป Daily Farm มาแทน,
];

function shot(htmlPath, pngPath, w, h) {
	execFileSync(CHROME, [
		"--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
		`--window-size=${w},${h}`, `--screenshot=${pngPath}`, "file:///" + htmlPath.replace(/\\/g, "/"),
	], { stdio: "ignore" });
}


// SAMPLE=1 → วาดแค่ตราตัวอย่างไอคอนใหม่ลง samples/ (ไม่แตะ png/)
if (process.env.SAMPLE) {
	const list = [
		{ file: "plant_1_100", cat: "plant", tier: 1, label: "100", icon: "v3plant1" },
		{ file: "fish_2_1K", cat: "fish", tier: 2, label: "1,000", icon: "v3fish2" },
		{ file: "level_3_500", cat: "level", tier: 3, label: "Lv.500", icon: "v3level3" },
	];
	fs.mkdirSync(path.join(OUT, "samples"), { recursive: true });
	const t = path.join(OUT, "_render.html");
	for (const b of list) {
		fs.writeFileSync(t, `<!doctype html><html><head><meta charset="utf-8"></head><body style="margin:0;overflow:hidden">${badgeSvg(b)}</body></html>`);
		shot(t, path.join(OUT, "samples", b.file + ".png"), 512, 512);
	}
	fs.writeFileSync(t, `<!doctype html><html><body style="margin:0;padding:24px;background:#e3e5e8;display:flex;gap:24px">${list.map((b) => `<img src="samples/${b.file}.png" style="width:380px;border-radius:50%">`).join("")}</body></html>`);
	shot(t, path.join(OUT, "samples", "preview.png"), 1260, 430);
	fs.unlinkSync(t); console.log("samples", list.length); process.exit(0);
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
const big = BADGES.map((b) => `<img src="png/${b.file}.png" style="width:300px;height:300px;border-radius:50%">`).join("");
const small = BADGES.map((b) => `<img src="png/${b.file}.png" style="width:100px;height:100px;border-radius:50%">`).join("");
fs.writeFileSync(tmp, `<!doctype html><html><body style="margin:0;padding:28px;background:#e3e5e8;overflow:hidden">
	<div style="display:flex;flex-wrap:wrap;gap:24px">${big}</div>
	<div style="display:flex;flex-wrap:wrap;gap:24px;margin-top:28px">${small}</div></body></html>`);
shot(tmp, path.join(OUT, "preview.png"), 2000, 2350);
fs.unlinkSync(tmp);
console.log("done", BADGES.length);
