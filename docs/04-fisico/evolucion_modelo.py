"""Figura de evolución del modelo: fragmento reporte–incidente en los niveles conceptual,
lógico y físico (pata de cuervo). Uso: python3 docs/04-fisico/evolucion_modelo.py docs/04-fisico/evolucion-modelo.png
Requiere Graphviz (dot) y Pillow."""
import subprocess, sys, tempfile, pathlib
from PIL import Image, ImageDraw, ImageFont

HEAD = ('digraph G {{ graph [rankdir=TB, nodesep=0.3, ranksep=0.9, pad=0.15, fontname="Liberation Sans"];'
        ' node [shape=plaintext, fontname="Liberation Sans", fontsize=12];'
        ' edge [dir=both, color="#333333", fontname="Liberation Sans", fontsize=11, arrowsize=1.0];\n{}\n}}')
def t(titulo, filas, color="#eeeeee"):
    h = f'<<table border="1" cellborder="0" cellspacing="0" cellpadding="4" color="#333333"><tr><td bgcolor="{color}"><b>{titulo}</b></td></tr>'
    return h + "".join(f'<tr><td align="left">{f}</td></tr>' for f in filas) + '</table>>'
small = lambda s: f'<font point-size="10">{s}</font>'

conceptual = HEAD.format(
 f'R [label={t("REPORTE", ["<u>id_reporte</u>", "descripcion", "fecha_reporte"])}];'
 f'I [label={t("INCIDENTE", ["<u>id_incidente</u>", "titulo", "descripcion", "fecha_creacion", "fecha_cierre"])}];'
 'R -> I [label="  describe\\n  (fecha_asociacion)", arrowtail=crowodot, arrowhead=crowodot];')

logico = HEAD.format(
 f'R [label={t("reporte", ["<u>id_reporte</u> "+small("PK"), "id_usuario "+small("FK"), "descripcion", "fecha_reporte", "id_ubicacion "+small("FK")])}];'
 f'RI [label={t("reporte_incidente", ["<u>id_reporte</u> "+small("PK, FK"), "<u>id_incidente</u> "+small("PK, FK"), "fecha_asociacion"], "#dddddd")}];'
 f'I [label={t("incidente", ["<u>id_incidente</u> "+small("PK"), "titulo", "descripcion", "id_categoria "+small("FK"), "id_ubicacion "+small("FK"), "id_estado "+small("FK"), "fecha_creacion", "fecha_cierre"])}];'
 'R -> RI [arrowtail=teetee, arrowhead=crowodot]; I -> RI [arrowtail=teetee, arrowhead=crowodot, dir=both]; {rank=same; R; I;}')

logico = logico.replace('{rank=same; R; I;}', '').replace('I -> RI [arrowtail=teetee, arrowhead=crowodot, dir=both];', 'RI -> I [arrowtail=crowodot, arrowhead=teetee];')

fis = lambda c, ty, extra="": f'{c} <font point-size="10">{ty}</font>' + (f' <font point-size="9">{extra}</font>' if extra else "")
fisico = HEAD.format(
 f'R [label={t("reporte", [fis("<u>id_reporte</u>","INT UNSIGNED","PK, AUTO_INCREMENT"), fis("id_usuario","INT UNSIGNED","NOT NULL, FK"), fis("descripcion","TEXT","NOT NULL"), fis("fecha_reporte","DATETIME","DEFAULT CURRENT_TIMESTAMP"), fis("id_ubicacion","INT UNSIGNED","NOT NULL, FK")])}];'
 f'RI [label={t("reporte_incidente", [fis("<u>id_reporte</u>","INT UNSIGNED","NOT NULL"), fis("<u>id_incidente</u>","INT UNSIGNED","NOT NULL"), fis("fecha_asociacion","DATETIME","DEFAULT CURRENT_TIMESTAMP"), small("PRIMARY KEY (id_reporte, id_incidente)"), small("INDEX fk_ri_incidente (id_incidente)"), small("FK fk_ri_reporte ON DELETE CASCADE"), small("FK fk_ri_incidente"), small("ENGINE = InnoDB")], "#dddddd")}];'
 f'I [label={t("incidente", [fis("<u>id_incidente</u>","INT UNSIGNED","PK, AUTO_INCREMENT"), fis("titulo","VARCHAR(160)","NOT NULL"), fis("descripcion","TEXT","NOT NULL"), fis("id_categoria","SMALLINT UNSIGNED","FK"), fis("id_ubicacion","INT UNSIGNED","FK"), fis("id_estado","TINYINT UNSIGNED","FK"), fis("fecha_creacion","DATETIME","DEFAULT CURRENT_TIMESTAMP"), fis("fecha_cierre","DATETIME","NULL"), small("CHECK fecha_cierre ≥ fecha_creacion"), small("INDEX idx_incidente_categoria_estado")])}];'
 'R -> RI [arrowtail=teetee, arrowhead=crowodot]; RI -> I [arrowtail=crowodot, arrowhead=teetee];')

tmp = pathlib.Path(tempfile.mkdtemp())
imgs = []
for n, src in enumerate([conceptual, logico, fisico]):
    (tmp/f"{n}.dot").write_text(src, encoding="utf-8")
    subprocess.run(["dot", "-Tpng", "-Gdpi=110", str(tmp/f"{n}.dot"), "-o", str(tmp/f"{n}.png")], check=True)
    imgs.append(Image.open(tmp/f"{n}.png").convert("RGB"))

F = "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"
FB = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
ft, fh, fx = ImageFont.truetype(FB, 30), ImageFont.truetype(FB, 24), ImageFont.truetype(F, 18)
titulos = ["1. Conceptual", "2. Lógico", "3. Físico (MySQL 8)"]
notas = [["Entidades y atributos", "Identificador subrayado", "Relación N:M directa", "Sin claves foráneas ni tipos"],
         ["La N:M se convierte en tabla puente", "PK compuesta (id_reporte, id_incidente)", "Aparecen las FK", "Relaciones 1:N con la tabla puente"],
         ["Tipos de datos de MySQL", "NOT NULL, DEFAULT, AUTO_INCREMENT", "Índices, CHECK y ON DELETE CASCADE", "Motor InnoDB"]]
gap, flecha, top = 40, 90, 70
alto_diag = max(i.height for i in imgs)
alto_notas = 30 * 4 + 20
W = sum(i.width for i in imgs) + 2 * flecha + 2 * gap + 2 * 20
H = top + 50 + alto_diag + alto_notas + 30
c = Image.new("RGB", (W, H), "white"); d = ImageDraw.Draw(c)
tt = "Evolución del modelo: relación entre reporte e incidente"
d.text(((W - d.textlength(tt, font=ft)) / 2, 18), tt, fill="black", font=ft)
x = 20
for k, im in enumerate(imgs):
    colw = im.width
    d.text((x + (colw - d.textlength(titulos[k], font=fh)) / 2, top + 10), titulos[k], fill="black", font=fh)
    c.paste(im, (x, top + 50 + (alto_diag - im.height) // 2))
    yn = top + 50 + alto_diag + 15
    for j, nt in enumerate(notas[k]):
        d.text((x + 10, yn + j * 30), "• " + nt, fill="black", font=fx)
    if k < 2:
        ax = x + colw + gap // 2; ay = top + 50 + alto_diag // 2
        d.line([ax, ay, ax + flecha - 15, ay], fill="black", width=4)
        d.polygon([(ax + flecha - 15, ay - 12), (ax + flecha + 5, ay), (ax + flecha - 15, ay + 12)], fill="black")
    x += colw + flecha + gap
c.save(sys.argv[1]); print(c.size)
