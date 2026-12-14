"""Compone la vista de descomposición: título, convenciones, nombres y diagrama.
Uso: twopi -Tpng -Gdpi=110 descomposicion.dot -o /tmp/arbol.png
     python3 componer_descomposicion.py /tmp/arbol.png descomposicion.png"""
import sys
from PIL import Image, ImageDraw, ImageFont
arbol = Image.open(sys.argv[1]).convert("RGB")
F = "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"
FB = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
titulo, f_txt, f_bold = ImageFont.truetype(F, 46), ImageFont.truetype(F, 22), ImageFont.truetype(FB, 24)
W = arbol.width + 60
banda = 250
lienzo = Image.new("RGB", (W, arbol.height + banda + 30), "white")
d = ImageDraw.Draw(lienzo)
t = "Vista de descomposición"
d.text(((W - d.textlength(t, font=titulo)) / 2, 22), t, fill="black", font=titulo)
# Convenciones (izquierda)
x0, y0 = 30, 95
conv = [("Sistema de información", "#fff2cc", "#d6b656"), ("Módulo", "#d5e8d4", "#82b366"),
        ("Submódulo", "#f8cecc", "#b85450"), ("Funcionalidad", "#e1d5e7", "#9673a6")]
ancho_c = 620
d.rectangle([x0, y0, x0 + ancho_c, y0 + 140], outline="black", width=2)
d.text((x0 + 14, y0 + 10), "Convenciones:", fill="black", font=f_bold)
for i, (txt, fill, borde) in enumerate(conv):
    cx = x0 + 18 + (i % 2) * 320; cy = y0 + 58 + (i // 2) * 42
    d.ellipse([cx, cy, cx + 30, cy + 26], fill=fill, outline=borde, width=2)
    d.text((cx + 40, cy), txt, fill="black", font=f_txt)
# Nombres (derecha)
nombres = ["Juan Pablo Sánchez Ibáñez", "William Daniel Bonilla Arias"]
ancho_n = 380; xn = W - ancho_n - 30
d.rectangle([xn, y0, xn + ancho_n, y0 + 140], outline="black", width=2)
d.text((xn + 14, y0 + 10), "Nombres:", fill="black", font=f_bold)
for i, n in enumerate(nombres):
    d.text((xn + 18, y0 + 55 + i * 34), n, fill="black", font=f_txt)
lienzo.paste(arbol, (30, banda))
lienzo.save(sys.argv[2])
print(lienzo.size)
