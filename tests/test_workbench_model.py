"""Auditoría reproducible del archivo MySQL Workbench versionado.
Ejecutar con: python -m unittest tests/test_workbench_model.py -v
No necesita MySQL ni paquetes externos.
"""
from pathlib import Path
import re
import unittest
import zipfile
import xml.etree.ElementTree as ET

BASE = Path(__file__).resolve().parents[1]
MWB = BASE / "docs/04-fisico/diagramERR.mwb"
PNG = BASE / "docs/04-fisico/diagrama ERR.png"
DDL = BASE / "database/01_schema.sql"

class WorkbenchModelTest(unittest.TestCase):
    def test_model_is_a_valid_workbench_archive(self):
        self.assertTrue(MWB.is_file(), "No existe el archivo .mwb versionado")
        with zipfile.ZipFile(MWB) as archive:
            self.assertIsNone(archive.testzip(), "Archivo .mwb ZIP corrupto")
            names = [name for name in archive.namelist()
                     if name.endswith(".mwb.xml")]
            self.assertTrue(names, "No se encontró document.mwb.xml dentro de .mwb")
            xml = ET.fromstring(archive.read(names[0]))

        # Workbench usa nodos <value type="object" struct-name="db.mysql.Table">
        # para las tablas del modelo y un hijo 'name' para su denominación.
        model_tables = set()
        model_views = set()
        model_schemas = set()
        for element in xml.iter():
            struct = element.attrib.get("struct-name", "")
            target = {
                "db.mysql.Table": model_tables,
                "db.mysql.View": model_views,
                "db.mysql.Schema": model_schemas
            }.get(struct)
            if target is None:
                continue
            for child in element:
                if child.attrib.get("key") == "name" and child.text:
                    target.add(child.text.strip())
                    break

        schema = DDL.read_text(encoding="utf-8")
        sql_tables = set(re.findall(r"(?im)^CREATE\s+TABLE\s+([a-z_]+)\s*\(", schema))
        self.assertEqual(len(sql_tables), 10, "El DDL no contiene las 10 tablas esperadas")
        self.assertEqual(model_tables, sql_tables,
                         f"Diferencia EER vs DDL: modelo={sorted(model_tables)}, SQL={sorted(sql_tables)}")
        self.assertIn("observaciudad", model_schemas)
        self.assertEqual(model_views, {
            "vw_incidentes_con_reportes",
            "vw_pendientes_por_zona",
            "vw_resumen_por_categoria"
        }, "Las vistas del EER difieren de las definidas en SQL")

    def test_png_is_present_and_readable(self):
        self.assertTrue(PNG.is_file(), "No existe imagen del modelo EER")
        data = PNG.read_bytes()
        self.assertTrue(data.startswith(b"\x89PNG\r\n\x1a\n"), "Imagen no es PNG")
        self.assertGreater(len(data), 1000, "La imagen parece incompleta")

if __name__ == "__main__":
    unittest.main()
