// node tools/harness/test_xboximg.js — the Xbox picture address rules
// (RetroAchievements/xboxImg.js), against the forms a device's log showed.
const fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../RetroAchievements/xboxImg.js"), "utf8").replace(/^\.pragma library$/m, "");
const X = {}; vm.runInNewContext(src + "\nthis.secure=secure;this.sized=sized;this.stripped=stripped;this.chain=chain;", X);
let bad = 0;
function eq(got, want, what) { const ok = JSON.stringify(got) === JSON.stringify(want); if (!ok) { bad++; console.log("FAIL " + what + "\n  got  " + JSON.stringify(got) + "\n  want " + JSON.stringify(want)); } else console.log("ok   " + what); }
const pic = "https://images-eds-ssl.xboxlive.com/image?url=_ypRc.tDkw6ss-&background=0xababab&mode=Padding&format=png";
eq(X.secure("http://images-eds.xboxlive.com/image?url=abc"), "https://images-eds-ssl.xboxlive.com/image?url=abc", "images-eds goes to its -ssl twin");
eq(X.secure("http://image.xboxlive.com/global/t.1/ach/0/1"), "https://image-ssl.xboxlive.com/global/t.1/ach/0/1", "image goes to its -ssl twin");
eq(X.secure("http://store-images.s-microsoft.com/image/apps.1.png"), "https://store-images.s-microsoft.com/image/apps.1.png", "the Store's host is https as it is");
eq(X.secure("http://example.org/a.png"), "http://example.org/a.png", "an unknown host stays http");
eq(X.secure("//images-eds-ssl.xboxlive.com/image?url=a"), "https://images-eds-ssl.xboxlive.com/image?url=a", "a scheme-less address gets https");
eq(X.secure("https://images-eds-ssl.xboxlive.com/image?url=a"), "https://images-eds-ssl.xboxlive.com/image?url=a", "https is left alone");
eq(X.sized(pic, 208), pic + "&w=208&h=208", "Padding without a size gets one");
eq(X.sized(pic + "&w=64&h=64", 208), pic + "&w=64&h=64", "Padding with a size is left alone");
eq(X.stripped(pic), "https://images-eds-ssl.xboxlive.com/image?url=_ypRc.tDkw6ss-", "the padding options come off");
eq(X.chain(pic, 208), [pic + "&w=208&h=208", "https://images-eds-ssl.xboxlive.com/image?url=_ypRc.tDkw6ss-", pic], "a gamerpic: sized, stripped, as it came");
eq(X.chain("http://images-eds.xboxlive.com/image?url=shot", 208), ["https://images-eds-ssl.xboxlive.com/image?url=shot", "http://images-eds.xboxlive.com/image?url=shot"], "a feed picture: the twin, then the http original");
eq(X.chain("", 208), [], "nothing in, nothing out");
process.exit(bad ? 1 : 0);
