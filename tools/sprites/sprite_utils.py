"""Gravação de folhas, manifestos e prévias de pixel art."""
from pathlib import Path
import json
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUTLINE = "#1b1424"


def save_png(image, path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    clean = Image.new("RGBA", image.size)
    clean.paste(image.convert("RGBA"))
    clean.save(path, format="PNG")


def write_json(path, data):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def sheet(frames, size, columns):
    rows = (len(frames) + columns - 1) // columns
    result = Image.new("RGBA", (size[0] * columns, size[1] * rows))
    for i, frame in enumerate(frames):
        result.paste(frame, ((i % columns) * size[0], (i // columns) * size[1]))
    return result


def preview(images, path, columns=4):
    """Prancha com nomes, fundo quadriculado e ampliação inteira 4×."""
    images = list(images)
    if not images:
        return
    scale, gap, label = 4, 8, 18
    measure = ImageDraw.Draw(Image.new("RGBA",(1,1)))
    w = max(max(im.width for _, im in images) * scale,
            max(int(measure.textlength(name)) + 4 for name,_ in images))
    h = max(im.height for _, im in images) * scale
    columns = min(columns, len(images))
    rows = (len(images) + columns - 1) // columns
    canvas = Image.new("RGBA", (columns * (w + gap) + gap, rows * (h + label + gap) + gap), "#30263a")
    d = ImageDraw.Draw(canvas)
    for i, (name, im) in enumerate(images):
        x = gap + (i % columns) * (w + gap)
        y = gap + (i // columns) * (h + label + gap)
        for yy in range(0, h, 16):
            for xx in range(0, w, 16):
                d.rectangle((x+xx, y+yy, x+min(xx+15,w-1), y+min(yy+15,h-1)),
                            fill="#52465e" if (xx//16+yy//16)%2 else "#635570")
        canvas.alpha_composite(im.resize((im.width*scale, im.height*scale), Image.Resampling.NEAREST), (x,y))
        d.text((x, y+h+2), name, fill="#f1e6d4")
    save_png(canvas, path)


def export_icons(category, icons, size=(16, 16)):
    records = {}
    images = []
    for name, im in icons.items():
        path = ROOT / "assets" / category / (name + ".png")
        save_png(im, path)
        records[name] = {"file": path.relative_to(ROOT).as_posix(), "rect": [0,0,*size], "layers": []}
        images.append((name, im))
    write_json(ROOT / "assets" / category / "manifest.json", {"frame_size": list(size), "sprites": records})
    preview(images, ROOT / "docs/img" / (category.replace("/", "_") + "_x4.png"), 6)
