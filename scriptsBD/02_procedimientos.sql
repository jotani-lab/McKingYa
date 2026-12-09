DELIMITER //

DROP PROCEDURE IF EXISTS sp_cadena_guardar//
CREATE PROCEDURE sp_cadena_guardar(
    IN p_idCadena BIGINT UNSIGNED,
    IN p_nombre VARCHAR(120),
    IN p_descripcion VARCHAR(500),
    IN p_activa TINYINT UNSIGNED,
    OUT p_idResultado BIGINT UNSIGNED
)
BEGIN
    IF p_nombre IS NULL OR CHAR_LENGTH(TRIM(p_nombre)) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la cadena es obligatorio';
    END IF;

    IF p_activa NOT IN (0, 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de la cadena debe ser 0 o 1';
    END IF;

    IF p_idCadena IS NULL THEN
        INSERT INTO Cadena (nombre, descripcion, activa)
        VALUES (TRIM(p_nombre), p_descripcion, p_activa);
        SET p_idResultado = LAST_INSERT_ID();
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM Cadena WHERE idCadena = p_idCadena
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cadena indicada no existe';
        END IF;

        UPDATE Cadena
        SET nombre = TRIM(p_nombre),
            descripcion = p_descripcion,
            activa = p_activa
        WHERE idCadena = p_idCadena;
        SET p_idResultado = p_idCadena;
    END IF;
END//

DROP PROCEDURE IF EXISTS sp_categoria_guardar//
CREATE PROCEDURE sp_categoria_guardar(
    IN p_idCategoria BIGINT UNSIGNED,
    IN p_idCadena BIGINT UNSIGNED,
    IN p_nombre VARCHAR(100),
    IN p_tipo VARCHAR(10),
    IN p_activa TINYINT UNSIGNED,
    OUT p_idResultado BIGINT UNSIGNED
)
BEGIN
    IF p_nombre IS NULL OR CHAR_LENGTH(TRIM(p_nombre)) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la categoria es obligatorio';
    END IF;

    IF p_tipo NOT IN ('PRODUCTO', 'COMBO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de categoria no es valido';
    END IF;

    IF p_activa NOT IN (0, 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de la categoria debe ser 0 o 1';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM Cadena WHERE idCadena = p_idCadena
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cadena indicada no existe';
    END IF;

    IF p_idCategoria IS NULL THEN
        INSERT INTO Categoria (idCadena, nombre, tipo, activa)
        VALUES (p_idCadena, TRIM(p_nombre), p_tipo, p_activa);
        SET p_idResultado = LAST_INSERT_ID();
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM Categoria WHERE idCategoria = p_idCategoria
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoria indicada no existe';
        END IF;

        UPDATE Categoria
        SET idCadena = p_idCadena,
            nombre = TRIM(p_nombre),
            tipo = p_tipo,
            activa = p_activa
        WHERE idCategoria = p_idCategoria;
        SET p_idResultado = p_idCategoria;
    END IF;
END//

DROP PROCEDURE IF EXISTS sp_item_guardar//
CREATE PROCEDURE sp_item_guardar(
    IN p_idItem BIGINT UNSIGNED,
    IN p_idCadena BIGINT UNSIGNED,
    IN p_idCategoria BIGINT UNSIGNED,
    IN p_tipo VARCHAR(10),
    IN p_nombre VARCHAR(160),
    IN p_descripcion VARCHAR(500),
    IN p_precio DECIMAL(10, 2),
    IN p_url_imagen VARCHAR(2048),
    IN p_activo TINYINT UNSIGNED,
    IN p_componentes JSON,
    OUT p_idResultado BIGINT UNSIGNED
)
BEGIN
    DECLARE v_tipo_actual VARCHAR(10);
    DECLARE v_cadena_actual BIGINT UNSIGNED;
    DECLARE v_nuevo BOOLEAN DEFAULT FALSE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_tipo NOT IN ('PRODUCTO', 'COMBO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo del item no es valido';
    END IF;

    IF p_nombre IS NULL OR CHAR_LENGTH(TRIM(p_nombre)) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del item es obligatorio';
    END IF;

    IF p_precio IS NULL OR p_precio <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio debe ser mayor que cero';
    END IF;

    IF p_activo NOT IN (0, 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La disponibilidad debe ser 0 o 1';
    END IF;

    IF p_tipo = 'COMBO' AND (
        p_componentes IS NULL
        OR JSON_TYPE(p_componentes) <> 'ARRAY'
        OR JSON_LENGTH(p_componentes) = 0
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un combo requiere al menos un componente';
    END IF;

    IF p_tipo = 'PRODUCTO' AND p_componentes IS NOT NULL AND (
        JSON_TYPE(p_componentes) <> 'ARRAY'
        OR JSON_LENGTH(p_componentes) > 0
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un producto no admite componentes';
    END IF;

    IF p_idItem IS NULL THEN
        SET v_nuevo = TRUE;
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM Item WHERE idItem = p_idItem
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El item indicado no existe';
        END IF;

        SELECT tipo, idCadena
        INTO v_tipo_actual, v_cadena_actual
        FROM Item
        WHERE idItem = p_idItem
        FOR UPDATE;

        IF v_tipo_actual <> p_tipo OR v_cadena_actual <> p_idCadena THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede cambiar el tipo ni la cadena del item';
        END IF;
    END IF;

    IF v_nuevo THEN
        INSERT INTO Item (
            idCadena, idCategoria, tipo, nombre, descripcion, precio, url_imagen, activo
        )
        VALUES (
            p_idCadena, p_idCategoria, p_tipo, TRIM(p_nombre), p_descripcion,
            p_precio, p_url_imagen, p_activo
        );
        SET p_idResultado = LAST_INSERT_ID();

        IF p_tipo = 'PRODUCTO' THEN
            INSERT INTO Producto (idItem, idCadena) VALUES (p_idResultado, p_idCadena);
        ELSE
            INSERT INTO Combo (idItem, idCadena) VALUES (p_idResultado, p_idCadena);
        END IF;
    ELSE
        UPDATE Item
        SET idCategoria = p_idCategoria,
            nombre = TRIM(p_nombre),
            descripcion = p_descripcion,
            precio = p_precio,
            url_imagen = p_url_imagen,
            activo = p_activo
        WHERE idItem = p_idItem;
        SET p_idResultado = p_idItem;
    END IF;

    IF p_tipo = 'COMBO' THEN
        DELETE FROM ComboComponente WHERE idCombo = p_idResultado;

        INSERT INTO ComboComponente (idCombo, idCadena, idProducto, cantidad)
        SELECT p_idResultado, p_idCadena, componentes.idProducto, componentes.cantidad
        FROM JSON_TABLE(
            p_componentes,
            '$[*]' COLUMNS (
                idProducto BIGINT UNSIGNED PATH '$.idItem' ERROR ON EMPTY ERROR ON ERROR,
                cantidad SMALLINT UNSIGNED PATH '$.cantidad' ERROR ON EMPTY ERROR ON ERROR
            )
        ) AS componentes;
    END IF;

    COMMIT;
END//

DROP PROCEDURE IF EXISTS sp_pedido_registrar//
CREATE PROCEDURE sp_pedido_registrar(
    IN p_idCliente BIGINT UNSIGNED,
    IN p_idCadena BIGINT UNSIGNED,
    IN p_lineas JSON,
    OUT p_idPedido BIGINT UNSIGNED,
    OUT p_total DECIMAL(12, 2)
)
BEGIN
    DECLARE v_lineas INT UNSIGNED DEFAULT 0;
    DECLARE v_invalidas INT UNSIGNED DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_PedidoLinea;
        RESIGNAL;
    END;

    IF p_lineas IS NULL OR JSON_TYPE(p_lineas) <> 'ARRAY' OR JSON_LENGTH(p_lineas) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido debe contener al menos una linea';
    END IF;

    START TRANSACTION;

    IF NOT EXISTS (
        SELECT 1 FROM Cliente WHERE idCliente = p_idCliente AND activo = TRUE
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente no existe o esta inactivo';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM Cadena WHERE idCadena = p_idCadena AND activa = TRUE
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cadena no existe o esta inactiva';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_PedidoLinea;
    CREATE TEMPORARY TABLE tmp_PedidoLinea (
        idItem BIGINT UNSIGNED NOT NULL,
        cantidad INT NOT NULL,
        precio_aceptado DECIMAL(10, 2) NOT NULL,
        PRIMARY KEY (idItem)
    ) ENGINE = InnoDB;

    INSERT INTO tmp_PedidoLinea (idItem, cantidad, precio_aceptado)
    SELECT lineas.idItem, lineas.cantidad, lineas.precioUnitario
    FROM JSON_TABLE(
        p_lineas,
        '$[*]' COLUMNS (
            idItem BIGINT UNSIGNED PATH '$.idItem' ERROR ON EMPTY ERROR ON ERROR,
            cantidad INT PATH '$.cantidad' ERROR ON EMPTY ERROR ON ERROR,
            precioUnitario DECIMAL(10, 2) PATH '$.precioUnitario' ERROR ON EMPTY ERROR ON ERROR
        )
    ) AS lineas;

    SELECT COUNT(*) INTO v_lineas FROM tmp_PedidoLinea;

    IF v_lineas = 0 OR EXISTS (
        SELECT 1
        FROM tmp_PedidoLinea
        WHERE cantidad <= 0 OR precio_aceptado <= 0
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Las cantidades y precios deben ser positivos';
    END IF;

    SELECT COUNT(*) INTO v_invalidas
    FROM tmp_PedidoLinea AS linea
    LEFT JOIN Item AS item ON item.idItem = linea.idItem
    WHERE item.idItem IS NULL
       OR item.idCadena <> p_idCadena
       OR item.activo = FALSE
       OR item.precio <> linea.precio_aceptado;

    IF v_invalidas > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hay Item inexistentes, no disponibles o con precio cambiado';
    END IF;

    SELECT SUM(linea.cantidad * item.precio)
    INTO p_total
    FROM tmp_PedidoLinea AS linea
    INNER JOIN Item AS item ON item.idItem = linea.idItem;

    INSERT INTO Pedido (
        idCliente, idCadena, estado, total
    )
    VALUES (p_idCliente, p_idCadena, 'CONFIRMADO', p_total);
    SET p_idPedido = LAST_INSERT_ID();

    INSERT INTO PedidoLinea (
        idPedido, idCadena, idItem, tipoItem, nombreItem, cantidad, precioUnitario
    )
    SELECT
        p_idPedido, p_idCadena, item.idItem, item.tipo, item.nombre,
        linea.cantidad, item.precio
    FROM tmp_PedidoLinea AS linea
    INNER JOIN Item AS item ON item.idItem = linea.idItem;

    DROP TEMPORARY TABLE tmp_PedidoLinea;
    COMMIT;
END//

DELIMITER ;
