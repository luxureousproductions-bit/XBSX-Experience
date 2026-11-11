import cv2, numpy as np, sys, os
A='/mnt/user-data/attachments/9d7f88aa-1ac7-54ae-b978-3d196e29ed09/'
OUT=sys.argv[1]; os.makedirs(OUT, exist_ok=True)
def matte_black(crop, solid_t=46, lo=13, hi=70, glow_on=True):
    """Key a near-black background out. The emblem's body (everything bright
    enough, with its dark insides filled) stays fully opaque and untouched;
    outside it the glow fades with its own brightness."""
    v = crop.max(axis=2).astype(np.float32)
    solid = (v > solid_t).astype(np.uint8)
    solid = cv2.morphologyEx(solid, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    # fill holes: flood the outside from the border
    h, w = solid.shape
    ff = solid.copy(); mask = np.zeros((h + 2, w + 2), np.uint8)
    for x in range(w):
        for y in (0, h - 1):
            if ff[y, x] == 0: cv2.floodFill(ff, mask, (x, y), 2)
    for y in range(h):
        for x in (0, w - 1):
            if ff[y, x] == 0: cv2.floodFill(ff, mask, (x, y), 2)
    body = (ff != 2).astype(np.float32)
    body = cv2.GaussianBlur(body, (0, 0), 0.8)
    glow = np.clip((v - lo) / (hi - lo), 0, 1) if glow_on else np.zeros_like(v)
    alpha = np.maximum(body, glow * (1 - body))
    rgb = crop.astype(np.float32)
    # outside the body the color was mixed with black: undo that
    a3 = np.clip(alpha, 0.04, 1)[..., None]
    un = np.clip(rgb / a3, 0, 255)
    b3 = body[..., None]
    rgb = rgb * b3 + un * (1 - b3)
    return np.dstack([rgb, alpha * 255]).astype(np.uint8)
def trim(img, pad=6):
    a = img[..., 3]; ys, xs = np.where(a > 8)
    y0, y1, x0, x1 = max(0, ys.min() - pad), min(a.shape[0], ys.max() + pad + 1), max(0, xs.min() - pad), min(a.shape[1], xs.max() + pad + 1)
    c = img[y0:y1, x0:x1]; h, w = c.shape[:2]; s = max(h, w)
    out = np.zeros((s, s, 4), np.uint8); oy, ox = (s - h) // 2, (s - w) // 2
    out[oy:oy + h, ox:ox + w] = c
    return out
src = cv2.imread(A + '7687eebd-image.png')
row1 = [(163,'1000'),(388,'3000'),(612,'5000'),(837,'10000'),(1062,'20000'),(1287,'35000'),(1511,'50000'),(1736,'75000')]
row2 = [(178,'100000'),(435,'200000'),(692,'500000'),(950,'1000000'),(1207,'3000000'),(1464,'5000000')]
for cx, n in row1:
    c = src[320-104:320+104, cx-104:cx+104]
    cv2.imwrite(f'{OUT}/gamerscore_{n}.png', trim(matte_black(c)))
for cx, n in row2:
    c = src[686-122:686+121, cx-126:cx+126]
    cv2.imwrite(f'{OUT}/gamerscore_{n}.png', trim(matte_black(c)))
# Mythic, unlocked: the jpg on black (the watermark is far outside this crop)
j = cv2.imread(A + 'daffe780-image.jpg')
c = j[120:526, 380:815]
cv2.imwrite(f'{OUT}/mythic.png', trim(matte_black(c, solid_t=44, glow_on=False)))
# Mythic, locked: the webp (gray on a very dark green; no glow to keep)
w = cv2.imread(A + '14408613-image.webp')
c = w[390:690, 520:850]
cv2.imwrite(f'{OUT}/mythic_locked.png', trim(matte_black(c, solid_t=44, glow_on=False)))
print('ok')
