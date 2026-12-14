"""Genera docs/02-conceptual/modelo-conceptual.dot y docs/03-logico/modelo-logico.dot (notación pata de cuervo).
Uso (desde la raíz): python3 docs/03-logico/generar_modelos.py docs && neato -Tpng -Gdpi=100 docs/02-conceptual/modelo-conceptual.dot -o docs/02-conceptual/modelo-conceptual.png && neato -Tpng -Gdpi=100 docs/03-logico/modelo-logico.dot -o docs/03-logico/modelo-logico.png"""
import sys, pathlib
out = pathlib.Path(sys.argv[1])
# (entidad, [(atributo, rol)]) rol: id = identificador / pk, fk, uq, '' normal
E = {
 "USUARIO":   [("id_usuario","id"),("nombre",""),("correo","uq"),("perfil",""),("fecha_registro",""),("activo","")],
 "REPORTE":   [("id_reporte","id"),("id_usuario","fk"),("descripcion",""),("fecha_reporte",""),("id_ubicacion","fk")],
 "INCIDENTE": [("id_incidente","id"),("titulo",""),("descripcion",""),("id_categoria","fk"),("id_ubicacion","fk"),("id_estado","fk"),("fecha_creacion",""),("fecha_cierre","")],
 "REPORTE_INCIDENTE": [("id_reporte","pkfk"),("id_incidente","pkfk"),("fecha_asociacion","")],
 "EVIDENCIA": [("id_evidencia","id"),("id_reporte","fk"),("uri_archivo",""),("tipo_mime",""),("descripcion",""),("fecha_carga","")],
 "SEGUIMIENTO":[("id_seguimiento","id"),("id_incidente","fk"),("id_usuario","fk"),("observacion",""),("fecha_seguimiento",""),("verificado","")],
 "HISTORIAL_ESTADO":[("id_historial","id"),("id_incidente","fk"),("id_estado_anterior","fk"),("id_estado_nuevo","fk"),("id_usuario_responsable","fk"),("fecha_cambio",""),("motivo","")],
 "CATEGORIA": [("id_categoria","id"),("nombre","uq"),("descripcion","")],
 "UBICACION": [("id_ubicacion","id"),("localidad",""),("barrio",""),("direccion_referencia",""),("latitud",""),("longitud","")],
 "ESTADO":    [("id_estado","id"),("nombre","uq"),("descripcion","")],
}
NOMBRE_CONC = {"HISTORIAL_ESTADO":"CAMBIO_ESTADO"}
# relaciones: (padre, hijo, verbo, card_padre, card_hijo, fk_label)
# card: '||' uno y solo uno, 'o|' cero o uno, 'o<' cero o muchos, '|<' uno o muchos
R = [
 ("USUARIO","REPORTE","presenta","||","o<"),
 ("UBICACION","REPORTE","localiza","||","o<"),
 ("UBICACION","INCIDENTE","localiza","||","o<"),
 ("CATEGORIA","INCIDENTE","clasifica","||","o<"),
 ("ESTADO","INCIDENTE","estado actual","||","o<"),
 ("REPORTE","EVIDENCIA","adjunta","||","o<"),
 ("INCIDENTE","SEGUIMIENTO","recibe","||","o<"),
 ("USUARIO","SEGUIMIENTO","redacta","||","o<"),
 ("INCIDENTE","HISTORIAL_ESTADO","historiza","||","o<"),
 ("USUARIO","HISTORIAL_ESTADO","registra","||","o<"),
 ("ESTADO","HISTORIAL_ESTADO","estado nuevo","||","o<"),
 ("ESTADO","HISTORIAL_ESTADO","estado anterior","o|","o<"),
]
ARROW = {"||":"teetee","o|":"teeodot","o<":"crowodot","|<":"crowtee"}
HEAD = ('digraph G {\n graph [layout=neato, splines=true, sep="+12", esep="+6", fontname="Liberation Sans", pad=0.25];\n'
        ' node [shape=plaintext, fontname="Liberation Sans", fontsize=15];\n'
        ' edge [dir=both, fontname="Liberation Sans", fontsize=13, color="#333333", arrowsize=1.1, fontcolor="#333333"];\n')
RANKS = [["USUARIO","CATEGORIA","UBICACION","ESTADO"],["REPORTE","INCIDENTE"],["EVIDENCIA","SEGUIMIENTO","HISTORIAL_ESTADO"]]

POS_C = {"UBICACION":(0,6.9),"CATEGORIA":(0,4.1),"ESTADO":(0,1.4),"REPORTE":(3.7,7.2),"INCIDENTE":(3.7,3.0),
         "EVIDENCIA":(7.4,8.3),"SEGUIMIENTO":(7.4,5.0),"HISTORIAL_ESTADO":(7.4,1.6),"USUARIO":(10.6,5.4)}
POS_L = {"UBICACION":(0,8.0),"CATEGORIA":(0,4.6),"ESTADO":(0,1.6),"REPORTE":(4.1,8.6),"REPORTE_INCIDENTE":(4.1,5.9),"INCIDENTE":(4.1,2.6),
         "EVIDENCIA":(8.4,9.4),"SEGUIMIENTO":(8.4,5.9),"HISTORIAL_ESTADO":(8.4,2.0),"USUARIO":(12.2,6.0)}
POS = POS_C
def tabla(nombre, filas, titulo, color):
    h = f'<<table border="1" cellborder="0" cellspacing="0" cellpadding="4" color="#333333"><tr><td bgcolor="{color}" align="center"><b>{titulo}</b></td></tr>'
    for item in filas:
        txt, port = item if isinstance(item, tuple) else (item, None)
        pa = f' port="{port}"' if port else ''
        h += f'<tr><td align="left"{pa}>{txt}</td></tr>'
    x, y = POS[nombre]
    return f' {nombre} [pos="{x},{y}!", label={h}</table>>];\n'

def conceptual():
    global POS
    POS = POS_C
    g = HEAD + ' label=<<b>Modelo conceptual</b> — entidades, atributos y relaciones (notación pata de cuervo)>; labelloc=t; fontsize=20;\n'
    for e, at in E.items():
        if e == "REPORTE_INCIDENTE": continue
        filas = [f"<u>{a}</u>" if r == "id" else a for a, r in at if r not in ("fk","pkfk")]
        g += tabla(e, filas, NOMBRE_CONC.get(e, e).replace("_"," "), "#eeeeee")
    for p, h, v, cp, ch in R:
        g += f' {p} -> {h} [label="{v}", arrowtail={ARROW[cp]}, arrowhead={ARROW[ch]}];\n'
    g += ' REPORTE -> INCIDENTE [label="describe\\n(fecha_asociacion)", arrowtail=crowodot, arrowhead=crowodot];\n'
    return g + '}\n'

def logico():
    global POS
    POS = POS_L
    g = HEAD + ' label=<<b>Modelo lógico relacional</b> — tablas, claves primarias (PK) y foráneas (FK)>; labelloc=t; fontsize=20;\n'
    for e, at in E.items():
        filas = []
        for a, r in at:
            tag = {"id":"PK","fk":"FK","uq":"UQ","pkfk":"PK, FK"}.get(r, "")
            txt = f"<u>{a}</u>" if r in ("id","pkfk") else a
            filas.append((f'{txt}  <font point-size="12">{tag}</font>' if tag else txt, a))
        g += tabla(e, filas, e.lower(), "#dddddd" if e == "REPORTE_INCIDENTE" else "#eeeeee")
    FKCOL = {("USUARIO","HISTORIAL_ESTADO"):"id_usuario_responsable"}
    for p, h, v, cp, ch in R:
        pk = E[p][0][0]
        fk = FKCOL.get((p, h), pk)
        if (p, h) == ("ESTADO","HISTORIAL_ESTADO"):
            fk = "id_estado_nuevo" if v == "estado nuevo" else "id_estado_anterior"
        g += f' {p} -> {h}:{fk} [arrowtail={ARROW[cp]}, arrowhead={ARROW[ch]}];\n'
    g += ' REPORTE -> REPORTE_INCIDENTE [arrowtail=teetee, arrowhead=crowodot];\n'
    g += ' INCIDENTE -> REPORTE_INCIDENTE [arrowtail=teetee, arrowhead=crowodot];\n'
    return g + '}\n'

(out/"02-conceptual/modelo-conceptual.dot").write_text("// Generado por gen_modelos.py\n"+conceptual(), encoding="utf-8")
(out/"03-logico/modelo-logico.dot").write_text("// Generado por gen_modelos.py\n"+logico(), encoding="utf-8")
