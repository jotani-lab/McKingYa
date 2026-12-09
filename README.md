# McKingYa

Web API para pedidos de comida rápida. Este repositorio contiene la **etapa 1**: solución .NET, estructura por capas, esquema MySQL, rutinas almacenadas, datos de prueba y pasos reproducibles para generar y restaurar un respaldo SQL. No incluye UML ni entregables de análisis de sistemas. Tampoco implementa todavía repositorios Dapper, reglas de negocio en servicios ni endpoints de negocio.

## Versiones

| Herramienta | Versión |
| --- | --- |
| .NET SDK | 10.0.115 (fijado en `global.json`) |
| Destino .NET | `net10.0` |
| C# | 14.0 |
| ASP.NET Core | 10.0 |
| MySQL Community Server | 8.4.13 LTS (`mysql:8.4.13`) |
| Dapper | 2.1.100 |
| MySqlConnector | 2.6.2 |
| Microsoft.AspNetCore.OpenApi | 10.0.16 |

Se necesita también Docker Engine con el complemento Docker Compose para iniciar MySQL. La imagen del servidor y el cliente `mysqldump` usados en los pasos de abajo son ambos de MySQL 8.4.13.

## Estructura y dependencias

```text
Solicitud HTTP
  -> ProyectoMinimalApi (ASP.NET Core Minimal API, OpenAPI)
      -> ProyectoMinimalApi.Services (reglas de negocio; pendiente de etapa 3)
          -> ProyectoMinimalApi.Persistence (Dapper y MySqlConnector; pendiente de etapa 2)
              -> MySQL 8.4.13
```

La API referencia los proyectos de servicios y persistencia para componer la aplicación; servicios referencia persistencia. No hay controllers. La ruta técnica `GET /health` permite comprobar que la API inicia; los endpoints del negocio se agregan en la etapa 4.

## Compilar y ejecutar la API

Desde la raíz del repositorio:

```bash
dotnet --version
dotnet restore McKingYa.sln
dotnet build McKingYa.sln --no-restore
dotnet test McKingYa.sln
```

La etapa 1 aún no contiene un proyecto de pruebas automatizadas. `dotnet test` sirve para validar la solución y se ampliará con pruebas en las siguientes etapas.

Iniciar la API:

```bash
ASPNETCORE_ENVIRONMENT=Development ASPNETCORE_URLS=http://localhost:5080 \
  dotnet run --project src/ProyectoMinimalApi
```

En otra terminal, comprobar la ruta de salud y el documento OpenAPI:

```bash
curl http://localhost:5080/health
curl http://localhost:5080/openapi/v1.json
```

La configuración de ejemplo para la futura conexión está en `src/ProyectoMinimalApi/appsettings.Example.json`. No contiene credenciales reales; sustituye `CAMBIAR` por la contraseña local. En esta etapa la API todavía no abre conexiones a MySQL.

## Iniciar MySQL y preparar la base

Para inicializar el MySQL local compartido del laboratorio, ejecuta el script equivalente al de Gran-DT12:

```bash
./scriptsBD/init_db.sh
```

Por defecto conecta por socket local como `5to_agbd`, crea `5to_McKingYa` si no existe, aplica los cuatro scripts y pide la contraseña sin mostrarla. La contraseña no está guardada en el código; para una ejecución no interactiva, puedes pasarla mediante `DB_PASSWORD`. El script no elimina ni modifica bases que ya tengan tablas: úsalo con una base vacía. Puedes cambiar la conexión mediante `DB_NAME`, `DB_USER`, `DB_HOST`, `DB_PORT` y `DB_PROTOCOL`; usa `DB_PROTOCOL=tcp` para conectarte por TCP.

Como alternativa, puedes usar una instancia aislada MySQL 8.4.13 con Docker Compose. En la raíz del repositorio, crea la configuración local:

```bash
cp .env.example .env
```

El valor inicial de `.env` es solo para desarrollo local. No lo uses en producción ni lo compartas. Inicia MySQL 8.4.13:

```bash
docker compose up -d --wait mysql
```

Compose crea la base vacía `5to_McKingYa`. Para esta alternativa, aplica los scripts **en este orden**; el cuarto valida tablas, datos y rutinas, registra un pedido de prueba por $7.300 y luego lo elimina:

```bash
for script in \
  scriptsBD/01_ddl.sql \
  scriptsBD/02_procedimientos.sql \
  scriptsBD/03_datos_prueba.sql \
  scriptsBD/04_verificar.sql
do
  docker compose exec -T mysql \
    sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" 5to_McKingYa' < "$script"
done
```

La validación debe terminar mostrando `OK: DDL, semillas, rutinas de catalogo y pedido transaccional` y un total de `7300.00`. Los clientes ficticios son `1001` (Ana Demo) y `1002` (Luis Demo). El caso de comprobación usa dos combos `10101` de $3.200 y una limonada `10003` de $900, guardados como dos líneas.

Las rutinas disponibles son `sp_cadena_guardar`, `sp_categoria_guardar`, `sp_item_guardar` y `sp_pedido_registrar`. El procedimiento de pedido valida cliente, cadena, ítems, disponibilidad y precios aceptados; inserta encabezado y líneas dentro de una transacción y devuelve el número y total por parámetros `OUT`.

## Generar y restaurar el respaldo

Después de aplicar y verificar los scripts, generar el respaldo en la raíz:

```bash
mkdir -p backups
docker compose exec -T mysql sh -c \
  'mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers --no-tablespaces 5to_McKingYa' \
  > backups/5to_McKingYa_etapa1.sql
```

`--routines` incluye los procedimientos almacenados. Para probar la restauración en una segunda base descartable:

```bash
docker compose exec -T mysql sh -c \
  'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "CREATE DATABASE 5to_McKingYa_restauracion CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci"'
docker compose exec -T mysql \
  sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" 5to_McKingYa_restauracion' \
  < backups/5to_McKingYa_etapa1.sql
docker compose exec -T mysql sh -c \
  'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" 5to_McKingYa_restauracion -e "SHOW TABLES; SHOW PROCEDURE STATUS;"'
```

El respaldo se genera sin fijar el nombre de la base de destino, por lo que también se puede restaurar con `mysql` en otra base vacía. Para empezar de nuevo, elimina únicamente el volumen local de esta base con `docker compose down -v` y vuelve a ejecutar los pasos de preparación.
