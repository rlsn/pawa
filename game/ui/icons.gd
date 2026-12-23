class_name Icons
## Module glyphs, written as compact vector strings and rasterised on demand.
## Tokens separated by ';'   f COL path = fill   s COL path = stroke   c COL x y r = disc   o COL x y r = ring

const Y := "ffd23f"; const R := "ff5a5f"; const B := "4d9dff"; const G := "39d98a"; const W := "f4f7ff"; const O := "ff8a3d"; const V := "b98aff"; const C := "7fe8ff"; const K := "2a2440"; const T := "8dff4a"
const ART := {
	"spark": "f ffd23f M20 3 8 18h7l-3 11 13-16h-8z", "pulse": "c ff6ad5 16 16 8;c ffffff 14 14 3;o ff6ad5 16 16 12", "nail": "f ffe9a8 M6 13h13q7 1 8 3q-1 2-8 3H6z;f d89b3a M6 13h5v6H6z",
	"buck": "c ffc46b 9 9 2.5;c ffc46b 17 6 2.5;c ffc46b 24 11 2.5;c ffc46b 12 17 2.5;c ffc46b 21 19 2.5;c ffc46b 15 25 2.5", "card": "f f4f7ff M4 9l22-3 2 15-22 3z;s 4d9dff M9 13l10-1.5M9.6 17l6-1",
	"ball": "c 66ffb3 18 13 7;s 66ffb3 M4 27q3-9 7-7M11 27q2-4 4-5", "fire": "f ff7a2f M16 3q9 8 8 16a8 8 0 0 1-16 0q0-5 4-8 0 4 2 5 3-5 2-13z;f ffd23f M16 16q4 4 3 8a3.5 3.5 0 0 1-7 0q1-4 4-8z",
	"frost": "f 8fe8ff M16 2l5 12-5 16-5-16z;f ffffff M16 2l1.5 12-1.5 16z", "zap": "s b7a0ff M5 4l8 9-5 2 10 7-4 2 12 6;c ffffff 26 29 2", "laser": "s ff3b5c M4 16h24;c ffffff 27 16 3;f c9d1e0 M2 12h9v8H2z",
	"rocket": "f e8ecf4 M20 4q7-1 8 0 1 1 0 8L16 23l-7-7z;f ff5a5f M10 14l-6 2 5 1zM17 22l-1 6-2-5z;f ffb35c M9 19q-5 2-5 9 7 0 9-5z;c 4d9dff 21 11 2.5", "nade": "c 5fae45 15 19 9;f 9aa7b8 M12 6h7v5h-7z;s 9aa7b8 M19 7q6 0 6 7;o ffd23f 24 6 2.5",
	"saw": "f d7deea M16 3l3 5 5-2 0 6 5 2-3 4 3 5-6 1-1 5-5-2-4 4-3-5-6 1 1-6-5-3 4-4-2-5 6 0 2-5z;c 2a2440 16 16 4;c ff5a5f 16 16 2", "sign": "f ff4242 M11 3h10l6 6v9l-6 6H11l-6-6V9z;s ffffff M10 14h12;s c9d1e0 M16 24v6",
	"bees": "c ffcf33 12 12 5;s 2a2118 M10 8v8M13 7.5v9;f ffffff M12 7q4-6 7-3-1 4-7 3z;c ffcf33 23 22 4;s 2a2118 M22 19v6;c ffcf33 9 25 3", "cat": "f c9b6ff M7 4l5 5h8l5-5 1 14q-2 9-10 9T6 18z;c 2a1a50 12 16 2;c 2a1a50 20 16 2;s 2a1a50 M14 21l2 1.5 2-1.5",
	"acid": "f c9d1e0 M13 3h6v8l7 14q1 4-3 4H9q-4 0-3-4l7-14z;f 8dff4a M11 17h10l4 8q1 3-2 3H9q-3 0-2-3z;c ffffff 14 23 1.6;c ffffff 19 21 1.2", "oil": "f d9c24a M16 3q9 12 9 18a9 9 0 0 1-18 0q0-6 9-18z;f fff2a8 M12 17q-2 3 0 6 1-3 0-6z",
	"water": "f 4aa8ff M16 3q9 12 9 18a9 9 0 0 1-18 0q0-6 9-18z;s bfe2ff M11 20q0 5 5 6", "molotov": "f 6fae7a M12 12h8l2 5v11H10V17z;f d8c8a0 M14 6h4v6h-4z;f ff7a2f M17 1q6 4 2 8-5 1-5-3 3 0 3-5z", "slash": "f 7dffea M4 26Q2 6 27 4 12 10 11 27z;f ffffff M7 24Q7 9 22 6 11 11 9 25z",
	"hubcap": "c a8c0d8 16 16 11;c 5b6a80 16 16 7;c e8ecf4 16 16 3;s e8ecf4 M16 6v6M16 20v6M6 16h6M20 16h6", "bowl": "c 3a3f8f 16 17 11;c ffffff 13 11 1.8;c ffffff 18 10 1.8;c ffffff 17 15 1.8", "plasma": "o a48bff 16 14 11;s e0d4ff M16 14l-7-5M16 14l8-3M16 14l-3 9M16 14l6 7;c ffffff 16 14 3;f 5b6a80 M10 26h12v4H10z",
	"hole": "o ff9a3d 16 16 12;o b06bff 16 16 9;c 05020c 16 16 7", "nado": "s c8e6e0 M5 6h22M8 11h16M10 16h13M13 21h8M15 26h4", "fworks": "s ff5ce1 M16 16V4M16 16l9-8M16 16l11 3;s 5cf2ff M16 16l6 10M16 16l-5 11M16 16L5 20;s ffe05c M16 16L6 8", "meteor": "c 8a4a2f 11 21 8;c 5e2f1e 9 20 2;c 5e2f1e 13 24 1.6;s ff7a2f M17 14L28 3M20 19l8-7M12 11l7-8",
	"sedan": "f ff4d4d M3 17l4-1 4-6h10l5 6 3 2v5H3z;f bfe2ff M12 12h4v4h-6zM18 12h3l3 4h-6z;c 1b1b22 9 23 3;c 1b1b22 23 23 3", "orbital": "f 5cf2ff M13 14h6l3 16H10z;f c9d1e0 M12 4h8v7h-8z;f 4d9dff M2 5h8v5H2zM22 5h8v5h-8z", "nuke": "c ffd23f 16 16 13;f 1b1b22 M16 16L10 6a11 11 0 0 1 12 0zM16 16H4.500a11 11 0 0 0 6 10zM16 16h11.500a11 11 0 0 1-6 10z;c 1b1b22 16 16 2.500",
	"drone": "f e8ecf4 M10 13h12v7H10z;c 5cf2ff 16 17 2.500;s c9d1e0 M10 14L5 9M22 14l5-5M2 8h7M23 8h7", "saw0": "f ff8a3d M3 12h9v10H3z;f d7deea M12 14h15l2 3-2 3H12z;s 2a2440 M14 14v2M18 14v2M22 14v2M14 20v-2M18 20v-2M22 20v-2", "boom": "f ff8a3d M16 2l3 8 8-4-3 8 6 4-7 2 1 8-6-5-5 7-1-8-9 1 6-6-6-6 8 0z;c fff2a8 16 17 4",
	"cryo": "s 8fe8ff M16 3v26M5 9l22 14M27 9L5 23;s ffffff M12 5l4 4 4-4M12 27l4-4 4 4", "heal": "o 7dff9a 16 16 12;f 7dff9a M13 8h6v5h5v6h-5v5h-6v-5H8v-6h5z", "bubble": "o 6ab8ff 16 16 12;s ffffff M9 13q2-5 7-5;c 6ab8ff 16 18 3", "stasis": "o c7a6ff 16 16 12;s c7a6ff M16 9v7l5 3;c c7a6ff 16 4 1.5",
	"tele": "o 4dffd2 9 21 6;o 4dffd2 23 10 6;s ffffff M12 17l8-5", "blink": "s 4dffd2 M4 16h8M8 9h6M8 23h6;f 4dffd2 M16 6l12 10-12 10z", "lift": "f d6fff4 M16 3l10 11h-6v7h-8v-7H6z;s 4dffd2 M8 26h16M11 30h10",
	"dmg": "f e8ecf4 M9 9h14l-2 20H11z;f ff6fa8 M9.500 14h13l-1 9h-11z;s ff5a5f M20 9l3-7", "heavy": "f 8a93a5 M10 12h12l5 16H5z;o 8a93a5 16 8 4", "crit": "o ff5a5f 16 16 10;s ff5a5f M16 2v8M16 22v8M2 16h8M22 16h8;c ffd23f 16 16 2.500", "fast": "s 7fe8ff M3 9h13q5 0 5-3.500M3 15h20q6 0 5 5M3 21h11q4 0 4 4", "lag": "o c9d1e0 16 16 11;s ffd23f M16 16V9M16 16h6;s ff5a5f M4 28L28 4",
	"home": "s ff6fc8 M4 26q2-16 16-14;f ff6fc8 M18 7l9 5-8 6z;c ffd23f 27 24 3", "aim": "s 39d98a M4 10V4h6M22 4h6v6M28 22v6h-6M10 28H4v-6;c 39d98a 16 16 4", "bounce": "s 66ffb3 M3 6l8 20 7-14 6 12 5-8;c ffffff 3 6 2.500", "pierce": "s ffd23f M2 16h22;f ffd23f M21 10l9 6-9 6z;s ff5a5f M10 6v20M16 6v20", "big": "c 39d98a 16 16 5;s 39d98a M5 11V5h6M27 21v6h-6M5 5l6 6M27 27l-6-6",
	"long": "f c9d1e0 M8 3h16v4l-6 9 6 9v4H8v-4l6-9-6-9z;f ffd23f M12 25l4-6 4 6z", "nolla": "o ff5a5f 16 16 11;s ff5a5f M9 9l14 14;s ffffff M16 10v6", "grav": "s b98aff M16 3v17;f b98aff M8 17h16l-8 11z", "float": "s 7fe8ff M16 29V12;f 7fe8ff M8 15h16L16 4z", "focus": "s 4d9dff M3 5l12 9M3 27l12-9M15 16h14;c ffffff 28 16 2.500",
	"m_boom": "c 2a2440 14 19 9;o ff8a3d 14 19 9;s ff8a3d M20 12l4-5;c ffd23f 26 5 3", "chain": "o ffd23f 9 9 5;o ffd23f 16 16 5;o ffd23f 23 23 5", "split": "s 39d98a M16 29V17L6 5M16 17V4M16 17L26 5;c 39d98a 6 5 3;c 39d98a 16 4 3;c 39d98a 26 5 3", "steal": "f ff3b5c M16 28Q3 18 5 10q4-7 11 0 7-7 11 0 2 8-11 18z;s ffffff M16 13v8M12 17h8",
	"orbit": "c ffd23f 16 16 4;o 4d9dff 16 16 11;c ffffff 25 10 3", "spiral": "s ff6fc8 M16 16q2-3 4 0t-4 5-8-5 8-9 12 9-10 12", "sine": "s 7fe8ff M2 16q3.500-14 7 0t7 0 7 0 7 0", "boomr": "s 39d98a M25 26V13q0-7-8-7H8;f 39d98a M11 1v11L3 6z", "accel": "f ff8a3d M3 6l9 10L3 26zM12 6l9 10-9 10zM21 6l9 10-9 10z", "phase": "f b98aff M4 4h9v24H4z;s ffffff M8 16h20M23 11l6 5-6 5",
	"kb": "s ffb84d M4 5v22M8 8v16;f ffb84d M14 11h7V5l9 11-9 11v-6h-7z", "quick": "f 7fe8ff M18 2L7 18h7l-3 12L25 13h-8l4-11z", "rech": "s 39d98a M26 16a10 10 0 1 1-4-8;f 39d98a M20 2l7 7-9 2z", "mana": "f 4d9dff M16 3q9 12 9 18a9 9 0 0 1-18 0q0-6 9-18z;f ffffff M14 15h4v4h4v4h-4v4h-4v-4h-4v-4h4z", "critwet": "f 4aa8ff M16 3q9 12 9 18a9 9 0 0 1-18 0q0-6 9-18z;s ffd23f M11 20h10M16 15v10", "critburn": "f ff7a2f M16 3q9 8 8 16a8 8 0 0 1-16 0q0-5 4-8 0 4 2 5 3-5 2-13z;s ffffff M11 20h10M16 15v10",
	"blood": "f c9d1e0 M9 5h14v18q0 5-7 5t-7-5z;f ff3b5c M9 13h14v10q0 5-7 5t-7-5z;s c9d1e0 M16 28v3", "gold": "c ffd23f 16 16 12;c d89b1a 16 16 9;s fff2a8 M20 11q-8-3-8 1.500t8 4-8 4M16 7v18", "chaos": "f b98aff M5 5h22v22H5z;s ffffff M12 12q0-4 4-4t4 4-4 5v2;c ffffff 16 23 1.800", "glass": "f bff2ff M7 4h18L18 17v9h5v3H9v-3h5v-9z;s ff5a5f M12 5l4 6-3 3", "omg": "f ffd23f M3 9l7 6 6-11 6 11 7-6-3 17H6z;c ff5a5f 16 20 2.500",
	"add_t": "o ffd23f 11 11 7;s ffd23f M16 16l10 10M26 18v8h-8", "add_tm": "o ffd23f 16 17 10;s ffd23f M16 17v-6M13 3h6", "add_d": "f e8ecf4 M6 14a10 10 0 0 1 20 0q0 5-4 7v5H10v-5q-4-2-4-7z;c 2a2440 12 15 2.500;c 2a2440 20 15 2.500",
	"x2": "c 39d98a 10 16 5;c 39d98a 22 16 5", "x3": "c 39d98a 16 8 4.500;c 39d98a 8 22 4.500;c 39d98a 24 22 4.500", "x4": "c 39d98a 9 9 4;c 39d98a 23 9 4;c 39d98a 9 23 4;c 39d98a 23 23 4", "x8": "c 39d98a 7 7 3;c 39d98a 16 5 3;c 39d98a 25 7 3;c 39d98a 5 16 3;c 39d98a 27 16 3;c 39d98a 7 25 3;c 39d98a 16 27 3;c 39d98a 25 25 3", "s2": "s 39d98a M16 28L8 6M16 28l9-20;c 39d98a 8 6 3;c 39d98a 25 8 3", "s3": "s 39d98a M16 28L5 9M16 28l1-22M16 28L28 11;c 39d98a 5 9 3;c 39d98a 17 6 3;c 39d98a 28 11 3",
	"fork": "s 39d98a M16 29V18L7 5M16 18l9-13", "trident": "s 39d98a M16 29V4M16 20Q6 18 6 6M16 20q10-2 10-14", "back": "s 39d98a M16 16V4M16 16v12;f 39d98a M10 9l6-7 6 7zM10 23l6 7 6-7z", "penta": "s 39d98a M16 3l8 24L3 12h26L8 27z",
	"dup2": "c d9b8ff 16 6 3;s d9b8ff M5 13h22;c d9b8ff 10 23 4;c d9b8ff 22 23 4", "dup3": "c d9b8ff 16 6 3;s d9b8ff M5 13h22;c d9b8ff 7 23 3.500;c d9b8ff 16 23 3.500;c d9b8ff 25 23 3.500", "alpha": "s d9b8ff M25 7q-4 18-12 18-7 0-7-8t7-8q8 0 12 16", "gamma": "s d9b8ff M6 8q7-3 10 9t0 12q-5-1 1-12L26 6", "omega": "s d9b8ff M5 27h7v-3Q6 20 6 14a10 10 0 0 1 20 0q0 6-6 10v3h7", "refresh": "s d9b8ff M26 12a11 11 0 0 0-20-1M6 20a11 11 0 0 0 20 1;f d9b8ff M3 3v10h10zM29 29V19H19z",
	"div4": "c d9b8ff 16 6 2.6;s d9b8ff M5 13h22;c d9b8ff 6 23 3;c d9b8ff 12.7 23 3;c d9b8ff 19.3 23 3;c d9b8ff 26 23 3", "div10": "c d9b8ff 16 4 2.4;s d9b8ff M4 10h24;c d9b8ff 5 18 2.3;c d9b8ff 10.5 18 2.3;c d9b8ff 16 18 2.3;c d9b8ff 21.5 18 2.3;c d9b8ff 27 18 2.3;c d9b8ff 5 26 2.3;c d9b8ff 10.5 26 2.3;c d9b8ff 16 26 2.3;c d9b8ff 21.5 26 2.3;c d9b8ff 27 26 2.3", "tau": "s d9b8ff M5 11q2-4 6-4h16M17 7q-4 9-3 15 1 5 6 3", "zeta": "s d9b8ff M9 5q3 3 13 1Q8 13 8 20q0 5 7 5 7 0 7 2.500 0 3-4 3", "mu": "s d9b8ff M9 8v21M9 8v9q0 6 6 6 7 0 7-7V8M22 16q0 7 4 7", "phi": "o d9b8ff 16 16 8;s d9b8ff M16 3v26", "sigma": "s d9b8ff M27 9H15M15 9q-8 0-8 8t8 8 8-8-8-8", "echo": "c d9b8ff 8 16 4;s d9b8ff M15 10q4 6 0 12M20 7q6 9 0 18M25 4q8 12 0 24", "rand": "f 8a5fd0 M5 5h22v22H5z;c d9b8ff 11 11 2.500;c d9b8ff 21 21 2.500;c d9b8ff 16 16 2.500", "rand3": "f 8a5fd0 M9 9h14v14H9z;c d9b8ff 16 16 3;s d9b8ff M5 11a12 12 0 0 1 19-5M27 21a12 12 0 0 1-19 5", "randx": "f 8a5fd0 M3 3h12v12H3z;f 8a5fd0 M17 7h12v12H17z;f 8a5fd0 M8 17h12v12H8z;c d9b8ff 9 9 2.200;c d9b8ff 23 13 2.200;c d9b8ff 14 23 2.200", "myriad": "s 39d98a M4 16h6M10 16L26 4M10 16l17-6M10 16h18M10 16l17 6M10 16l16 12", "if_shots": "s d9b8ff M4 28h24;c ffd23f 7 8 2.200;c ffd23f 14 5 2.200;c ffd23f 21 8 2.200;c ffd23f 27 5 2.200;c ffd23f 10 15 2.200;c ffd23f 18 14 2.200;c ffd23f 25 16 2.200;s d9b8ff M10 23h12", "if_else": "s d9b8ff M16 29V18M16 18L6 7;s 5a3a9a M16 18L26 7;f d9b8ff M3 4h9l-7 8z", "if_end": "s d9b8ff M12 4h12v24H12M4 16h13;f d9b8ff M15 10l6 6-6 6z",
	"if_low": "f ff5a5f M16 27Q3 18 5 10q4-7 11 0 7-7 11 0 2 8-11 17z;s 2a2440 M17 7l-4 7 6 3-4 8", "if_air": "s 7fe8ff M4 24h24;f d9b8ff M16 3l8 9h-5v7h-6v-7H8z", "if_mob": "c d9b8ff 16 9 4;c d9b8ff 7 14 3;c d9b8ff 25 14 3;f d9b8ff M10 27q0-11 6-11t6 11z;s d9b8ff M4 26q0-7 3-7M28 26q0-7-3-7", "if_alt": "s d9b8ff M4 24V8h8v16h8V8h8v16",
	"p_shoes": "f ff5a5f M3 11l8-3q3 7 10 7 8 1 8 8H3z;f ffffff M3 23h26v3H3z;s ffffff M12 12l3-2M15 15l3-2", "p_jump": "s ffb84d M6 28h20M9 24l14-3M9 18l14-3M9 24q14-1 14-3M9 18q14-1 14-3;f ffb84d M16 2l6 7H10z", "p_batt": "f 39d98a M5 10h20v13H5z;f 39d98a M25 14h3v5h-3z;f ffffff M16 11l-6 6h4l-1 5 6-6h-4z", "p_hard": "f ffc93d M5 20a11 11 0 0 1 22 0z;f d89b1a M2 20h28v4H2z;f ffe08a M13 8h6v12h-6z",
	"p_heal": "f e8ecf4 M4 15h24q0 13-12 13T4 15z;s ffb84d M11 11q-3-3 0-7M17 11q-3-3 0-7M23 11q-3-3 0-7", "p_gold": "f 39d98a M3 8h26v16H3z;c d6ffe4 16 16 5;s 1d8a55 M16 13v6", "p_dash": "f e8ecf4 M5 10h17v11q0 6-8 6t-9-6z;s e8ecf4 M22 13h5v7h-5;s c9a27a M10 6V3M15 6V3", "p_crit": "f b98aff M16 3l3 9 10 1-8 6 3 10-8-6-8 6 3-10-8-6 10-1z",
	"m_fire": "f ff7a2f M16 3q9 8 8 16a8 8 0 0 1-16 0q0-5 4-8 0 4 2 5 3-5 2-13z", "m_ice": "s 8fe8ff M16 3v26M5 9l22 14M27 9L5 23", "m_zap": "f b7a0ff M20 3 8 18h7l-3 11 13-16h-8z", "m_tox": "f 8dff4a M6 14a10 10 0 0 1 20 0q0 5-4 7v5H10v-5q-4-2-4-7z;c 1d3a10 12 15 2.500;c 1d3a10 20 15 2.500", "m_wet": "f 4aa8ff M16 3q9 12 9 18a9 9 0 0 1-18 0q0-6 9-18z",
	"t_fire": "s ff7a2f M3 25q6-9 12-4t13-13;c ffd23f 28 7 3;f ff7a2f M8 13q4 4 2 7-4 1-4-2 0-2 2-5z", "t_tox": "s 8dff4a M3 25q6-9 12-4t13-13;c ffffff 28 7 3;c 8dff4a 9 13 2.500", "t_oil": "s a3913b M3 25q6-9 12-4t13-13;c ffffff 28 7 3;f a3913b M9 9q4 6 0 8-4-2 0-8z",
	"heartwood": "f 6b4a33 M12 30V17L5 10l3-3 5 5V3h6v9l5-5 3 3-7 7v13z;c 8dff4a 7 8 4;c 8dff4a 16 5 4;c 8dff4a 25 8 4;c ffd23f 16 20 3",
	"sixteen": "f f4f7ff M4 6h24v12H4z;s 4d9dff M8 10v5M12 10h4M12 10v5h4v-2h-4M21 10h.1;s 8fe8ff M8 22l-3 6M16 22v7M24 22l3 6;o 4d9dff 23 11 1.5", "rushhour": "f ff4d4d M3 11l3-5h7l3 5v5H3z;f ffd23f M16 21l3-5h7l3 5v6H16z;c 1b1b22 6 17 2.500;c 1b1b22 13 17 2.500;c 1b1b22 19 27 2.500;c 1b1b22 26 27 2.500;s 5cf2ff M19 8h9M2 24h9",
	"halflife": "o c8ff4a 16 16 13;o c8ff4a 16 16 8.500;c ffd23f 16 16 4.500;s c8ff4a M16 1v4M16 27v4M1 16h4M27 16h4", "dnd": "f ffe27a M16 2l12 5v9q0 10-12 14Q4 26 4 16V7z;s c0392b M10 16h12;s 2a2440 M9 8l3 2", "crosspromo": "f ff3d9a M3 12h7l10-7v22l-10-7H3z;s 5cf2ff M24 11q4 5 0 10;s ffd23f M6 21l2 7h4",
	"ember": "f ff8ae8 M16 4q8 9 7 15a7 7 0 0 1-14 0q0-5 4-8 1 3 2 4 2-5 1-11z;c ffffff 16 21 3", "tire": "c 2b2b33 16 16 13;c 8a93a5 16 16 7;c 2b2b33 16 16 3;s 5b6a80 M16 3v3M16 26v3M3 16h3M26 16h3",
	"icicle": "f 9ff0ff M9 3h14l-5 14-2 12-2-12z;f ffffff M12 3h4l-1 14z", "spit": "f a6ff4d M7 8q9-6 16 3 6 9-3 15-9 4-14-4-4-8 1-14z;c ffffff 13 13 2.500;c 5fae1a 20 20 2.500", "claw": "s ffd0d0 M7 5q8 9 4 23M15 4q8 10 4 25M23 5q7 9 4 21",
	"lifeboat": "f ff9040 M3 14h26l-4 10H7z;f f7f9ff M9 8h14v6H9z;s ffffff M5 18h22", "ad": "f ff4fd8 M3 6h26v20H3z;f ffffff M6 11h20v12H6z;s ff4fd8 M22 7l4 3M26 7l-4 3;f 2a2440 M9 14h8v2H9zM9 18h13v2H9z",
	"pot": "f 5a3fd0 M16 2l11 8v12l-11 8L5 22V10z;f a98bff M16 7l7 5v8l-7 5-7-5v-8z;f ffffff M17 10l-5 7h3l-1 5 5-7h-3z", "heart": "f ff5a7a M16 28Q3 18 5 10q4-7 11 0 7-7 11 0 2 8-11 18z;f ffc0cc M9 11q1-3 4-2-3 1-4 5z", "perk": "f ffd23f M16 2l4 9 10 1-7 7 2 10-9-5-9 5 2-10-7-7 10-1z", "coin": "c ffd23f 16 16 11;c e0a020 16 16 8;s fff2a8 M16 11v10",
	"cola": "f ff4d5e M9 8h14v18q0 3-3 3h-8q-3 0-3-3z;f c9d1e0 M10 4h12v4H10z;s ffffff M9 21q6-7 14-6", "brew": "f 4a2f20 M9 10h14l-2 19H11z;f e8ecf4 M7 6h18v4H7z;f 4d9dff M9.800 16h12.500l-.8 7H10.600z", "rage": "f ffb02e M9 8h14v18q0 3-3 3h-8q-3 0-3-3z;f 2a2440 M10 4h12v4H10z;f ff3b3b M18 11l-6 9h4l-1 6 6-9h-4z", "soup": "f 9aa7b8 M4 14h24q0 14-12 14T4 14z;f 6b7686 M9 10h14l3 4H6z;s ffffff M10 19l4 3 5-4",
}
## One shape for each type of potential, painted in the colours of its rarity: D dark, M middle, L light.
const POTS := {
	"Rapid": "s L M2 9h6M1 16h8M2 23h6;f M M10 4L30 16 10 28 15 16z;f L M10 4L30 16H15z",
	"Patient": "f M M8 6h16l-5.800 10L24 26H8l5.800-10z;f L M16 17l5.200 8.500H10.800zM12.300 11h7.400L16 16z;f D M5 2h22v5H5zM5 25h22v5H5z",
	"Deep": "f D M16 1l11 16q2 14-11 14T5 17z;f M M16 8l7.500 11q1 9-7.500 9T8.500 19z;f L M16 15l4 6q.5 5-4 5t-4-5z",
	"Restless": "f M M16 16V3Q26 4 25 11z;f L M16 16H29Q28 26 21 25z;f M M16 16V29Q6 28 7 21z;f L M16 16H3Q4 6 11 7z;c D 16 16 3",
	"Vast": "f L M11.4 16l2.3-4h4.6l2.3 4-2.3 4h-4.6z;f M M11.4 7.2l2.3-4h4.6l2.3 4-2.3 4h-4.6z;f M M11.4 24.8l2.3-4h4.6l2.3 4-2.3 4h-4.6z;f D M3.7 11.6l2.3-4h4.6l2.3 4-2.3 4h-4.6z;f D M19.1 11.6l2.3-4h4.6l2.3 4-2.3 4h-4.6z;f D M3.7 20.4l2.3-4h4.6l2.3 4-2.3 4h-4.6z;f D M19.1 20.4l2.3-4h4.6l2.3 4-2.3 4h-4.6z",
	"Precise": "s D M4 10V4h6M22 4h6v6M28 22v6h-6M10 28H4v-6;f M M16 3l6 13-6 13-6-13z;f L M16 3l6 13h-6z;f D M16 29l-6-13h6z",
	"Balanced": "c D 16 16 13.5;f L M16 2.500a13.500 13.500 0 0 1 0 27a6.750 6.750 0 0 1 0-13.500a6.750 6.750 0 0 0 0-13.500z;c L 16 9.250 2.4;c D 16 22.750 2.4",
	"Chaotic": "f D M14 2l4 8 9-6-4 11 8 5-9 2 1 9-7-6-9 6 3-10-9-2 8-5-4-9 8 5z;f M M16 9l3 5 5 1-4 4 1 5-5-3-5 2 1-5-4-4 5-1z;c L 16 16.5 2.6",
	"Latent Spark": "f M M16 2q2 12 14 14-12 2-14 14-2-12-14-14 12-2 14-14z;c L 16 16 4",
	"Bad Temper": "s M M13 4q1 8-9 9M19 4q-1 8 9 9M13 28q1-8-9-9M19 28q-1-8 9-9;c L 16 16 3.4",
}
static var cache := {}

static func pot(p: Dictionary) -> String:
	## The icon id of a potential: its type and grade, read from the name.
	var n: String = p.name; return "pot:%s:%d" % [n if POTS.has(n) else n.get_slice(" ", 0), p.rar]

static func svg(id: String) -> String:
	var key := id; var badge := ""
	if not ART.has(id):
		for s in ["_2t", "_tm", "_t"]:
			if id.ends_with(s): key = id.trim_suffix(s); badge = s; break
	var o := ""
	var art := str(ART.get(key, "c c9d1e0 16 16 8")); var paint := {}
	if id.begins_with("pot:"):
		var q := id.split(":"); var c: Color = Mods.RARITY_COLOR[int(q[2])]; art = POTS.get(q[1], ART.pot); paint = {"D": c.darkened(0.45).to_html(false), "M": c.darkened(0.06).to_html(false), "L": c.lightened(0.55).to_html(false)}
		if q.size() > 3: o += "<g transform='translate(16 16) scale(.72) translate(-16 -16)'>"; o = "<circle cx='16' cy='16' r='15' fill='#17122b' stroke='#%s' stroke-width='1.6'/>" % paint.M + o      # out in the world, on a dark disc
	for tok in art.split(";"):
		var p := tok.strip_edges().split(" ", true, 2); p[1] = paint.get(p[1], p[1])
		match p[0]:
			"f": o += "<path d='%s' fill='#%s'/>" % [p[2], p[1]]
			"s": o += "<path d='%s' fill='none' stroke='#%s' stroke-width='2.8' stroke-linecap='round' stroke-linejoin='round'/>" % [p[2], p[1]]
			"c", "o":
				var n := p[2].split(" ")
				o += "<circle cx='%s' cy='%s' r='%s' %s/>" % [n[0], n[1], n[2], "fill='#%s'" % p[1] if p[0] == "c" else "fill='none' stroke='#%s' stroke-width='2.8'" % p[1]]
	if id.begins_with("pot:") and id.count(":") > 2: o += "</g>"
	if badge != "":
		o += "<circle cx='25' cy='25' r='7' fill='#17122b'/><circle cx='25' cy='25' r='5.5' fill='#ffd23f'/>"
		o += {"_t": "<path d='M25 21.500v7M22.500 26l2.500 2.500 2.500-2.500' fill='none' stroke='#17122b' stroke-width='1.8'/>", "_tm": "<path d='M25 21.500v4h3' fill='none' stroke='#17122b' stroke-width='1.8'/>", "_2t": "<path d='M23.300 22v6M26.700 22v6' stroke='#17122b' stroke-width='1.8'/>"}[badge]
	return "<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'>" + o + "</svg>"

static func tex(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var img := Image.new()
	if img.load_svg_from_string(svg(id), 3.0) != OK: img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	cache[id] = t
	return t
