# EPH INDEC, 2.º trimestre 2026

Hice este proyecto con los microdatos de la Encuesta Permanente de Hogares. Cada cálculo lo resolví en SQL y en Python, y comparé los resultados para ver que den lo mismo.

Las consultas SQL están en la carpeta `sql`, una para BigQuery (`eph_bigquery.sql`) y otra para SQLite (`eph_consultas.sql`). El análisis en Python está en `notebooks/eph_analisis.ipynb`, ya ejecutado, así que se puede ver directo en GitHub sin correr nada.

## Objetivos
- Comparar la actividad, el empleo y la desocupación entre regiones.
- Ver cómo cambia la desocupación según la edad, en mayores de 18 años.
- Medir cuánto cambia el ingreso con el nivel educativo.
- Identificar dónde hay más asalariados sin descuento jubilatorio.
- Relacionar el nivel educativo de quien encabeza el hogar con el ingreso de la familia, cruzando las bases de personas y hogares.

## Hallazgos
La desocupación entre los 18 y los 29 años es de 15,3%, contra 6,3% entre los 30 y los 44, 5,3% entre los 45 y los 64 y 3,6% de los 65 en adelante.

Quienes terminaron estudios superiores ganan 2,8 veces lo que ganan quienes no terminaron la primaria.

El porcentaje de asalariados sin descuento jubilatorio va de 22,1% en Patagonia a 46,5% en Cuyo. Según el nivel educativo, baja de 70,8% entre quienes tienen primaria incompleta a 17,4% entre quienes completaron el nivel superior.

En los hogares donde el jefe o la jefa completó estudios superiores, el ingreso per cápita familiar es 2,9 veces el de los hogares donde no terminó la primaria.

![Desocupación por edad](img/02_desocupacion_edad.png)
![Ingreso por nivel educativo](img/03_ingreso_educacion.png)
![Asalariados sin descuento jubilatorio](img/04_asalariados_sin_descuento_jubilatorio.png)

## Cómo está armado
```
sql/eph_bigquery.sql         consultas para BigQuery
sql/eph_consultas.sql        las mismas consultas para SQLite
notebooks/eph_analisis.ipynb análisis completo con resultados
img/                         gráficos
```

## Para correrlo
1. Bajar de la web de INDEC las bases de usuarios del segundo trimestre de 2026, personas y hogares, y dejarlas en `data/`.
2. `pip install -r requirements.txt`
3. Abrir `notebooks/eph_analisis.ipynb` y ejecutar todo.

## Cosas a tener en cuenta
- Las cifras están expandidas con los ponderadores de la EPH (PONDERA, PONDIIO y PONDIH).
- Edad, ingresos y empleo sin descuento jubilatorio se miden solo para mayores de 18 años.
- "Sin descuento jubilatorio" es la forma que tiene la EPH de aproximar el empleo no registrado, y solo aplica a asalariados. No incluye a los independientes.
- El decil de ingreso (DECCFR) lo calcula INDEC dentro de cada región.
- La EPH cubre aglomerados urbanos y el análisis es descriptivo, no explica causas.

Fuente: INDEC, Encuesta Permanente de Hogares, microdatos de usuarios.

Adrián Zaracho · [LinkedIn](https://www.linkedin.com/in/adrian-zaracho-98791997)
