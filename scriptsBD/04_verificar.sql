DROP PROCEDURE IF EXISTS sp_verificar_etapa1;
DELIMITER //

CREATE PROCEDURE sp_verificar_etapa1()
BEGIN
    DECLARE v_idCadena BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_idCategoria BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_idItem BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_idPedido BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_total DECIMAL(12, 2) DEFAULT NULL;
    DECLARE v_cantidad INT UNSIGNED DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_idPedido IS NOT NULL THEN
            DELETE FROM Pedido WHERE idPedido = v_idPedido;
        END IF;
        IF v_idItem IS NOT NULL THEN
            DELETE FROM Item WHERE idItem = v_idItem;
        END IF;
        IF v_idCategoria IS NOT NULL THEN
            DELETE FROM Categoria WHERE idCategoria = v_idCategoria;
        END IF;
        IF v_idCadena IS NOT NULL THEN
            DELETE FROM Cadena WHERE idCadena = v_idCadena;
        END IF;
        RESIGNAL;
    END;

    SELECT COUNT(*) INTO v_cantidad FROM Cliente;
    IF v_cantidad <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Se esperaban dos clientes de prueba';
    END IF;

    SELECT COUNT(*) INTO v_cantidad FROM Cadena;
    IF v_cantidad <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Se esperaban dos cadenas de prueba';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM Item
        WHERE idItem = 10101 AND tipo = 'COMBO' AND precio = 3200.00 AND idCadena = 1
    ) OR NOT EXISTS (
        SELECT 1 FROM Item
        WHERE idItem = 10003 AND tipo = 'PRODUCTO' AND precio = 900.00 AND idCadena = 1
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se encontraron los items del caso de $7300';
    END IF;

    CALL sp_cadena_guardar(NULL, 'Cadena temporal de verificacion', NULL, 1, v_idCadena);
    CALL sp_categoria_guardar(NULL, v_idCadena, 'Categoria temporal', 'PRODUCTO', 1, v_idCategoria);
    CALL sp_item_guardar(
        NULL, v_idCadena, v_idCategoria, 'PRODUCTO', 'Item temporal',
        'Creado por la verificacion de etapa 1', 1.00, NULL, 1, NULL, v_idItem
    );

    IF NOT EXISTS (
        SELECT 1 FROM Producto WHERE idItem = v_idItem AND idCadena = v_idCadena
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'sp_item_guardar no creo el producto';
    END IF;

    DELETE FROM Item WHERE idItem = v_idItem;
    SET v_idItem = NULL;
    DELETE FROM Categoria WHERE idCategoria = v_idCategoria;
    SET v_idCategoria = NULL;
    DELETE FROM Cadena WHERE idCadena = v_idCadena;
    SET v_idCadena = NULL;

    CALL sp_pedido_registrar(
        1001,
        1,
        JSON_ARRAY(
            JSON_OBJECT('idItem', 10101, 'cantidad', 2, 'precioUnitario', 3200.00),
            JSON_OBJECT('idItem', 10003, 'cantidad', 1, 'precioUnitario', 900.00)
        ),
        v_idPedido,
        v_total
    );

    IF v_total <> 7300.00 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El total del pedido de prueba no fue $7300';
    END IF;

    SELECT COUNT(*) INTO v_cantidad
    FROM PedidoLinea
    WHERE idPedido = v_idPedido;

    IF v_cantidad <> 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido de prueba debe tener dos lineas';
    END IF;

    DELETE FROM Pedido WHERE idPedido = v_idPedido;
    SET v_idPedido = NULL;

    SELECT 'OK: DDL, semillas, rutinas de catalogo y pedido transaccional' AS resultado,
           v_total AS total_caso;
END//

DELIMITER ;

CALL sp_verificar_etapa1();
DROP PROCEDURE sp_verificar_etapa1;
