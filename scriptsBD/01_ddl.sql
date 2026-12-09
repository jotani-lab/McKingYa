CREATE TABLE Cliente (
    idCliente BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(120) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    Creado TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idCliente)
) ENGINE = InnoDB;

CREATE TABLE Cadena (
    idCadena BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(120) NOT NULL,
    descripcion VARCHAR(500) NULL,
    activa BOOLEAN NOT NULL DEFAULT TRUE,
    Creado TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idCadena),
    UNIQUE KEY uq_cadenas_nombre (nombre)
) ENGINE = InnoDB;

CREATE TABLE Categoria (
    idCategoria BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    idCadena BIGINT UNSIGNED NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    tipo ENUM('PRODUCTO', 'COMBO') NOT NULL,
    activa BOOLEAN NOT NULL DEFAULT TRUE,
    Creado TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idCategoria),
    UNIQUE KEY uq_categorias_cadena_nombre (idCadena, nombre),
    UNIQUE KEY uq_categorias_id_cadena_tipo (idCategoria, idCadena, tipo),
    CONSTRAINT fk_categorias_cadena
        FOREIGN KEY (idCadena) REFERENCES Cadena (idCadena)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Item (
    idItem BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    idCadena BIGINT UNSIGNED NOT NULL,
    idCategoria BIGINT UNSIGNED NOT NULL,
    tipo ENUM('PRODUCTO', 'COMBO') NOT NULL,
    nombre VARCHAR(160) NOT NULL,
    descripcion VARCHAR(500) NULL,
    precio DECIMAL(10, 2) NOT NULL,
    url_imagen VARCHAR(2048) NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    Creado TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idItem),
    UNIQUE KEY uq_items_id_cadena_tipo (idItem, idCadena, tipo),
    KEY ix_items_catalogo (idCadena, idCategoria, activo, nombre),
    CONSTRAINT chk_items_precio CHECK (precio > 0),
    CONSTRAINT fk_items_categoria
        FOREIGN KEY (idCategoria, idCadena, tipo)
        REFERENCES Categoria (idCategoria, idCadena, tipo)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Producto (
    idItem BIGINT UNSIGNED NOT NULL,
    idCadena BIGINT UNSIGNED NOT NULL,
    tipo ENUM('PRODUCTO', 'COMBO') NOT NULL DEFAULT 'PRODUCTO',
    PRIMARY KEY (idItem),
    UNIQUE KEY uq_productos_id_cadena (idItem, idCadena),
    CONSTRAINT chk_productos_tipo CHECK (tipo = 'PRODUCTO'),
    CONSTRAINT fk_productos_item
        FOREIGN KEY (idItem, idCadena, tipo)
        REFERENCES Item (idItem, idCadena, tipo)
        ON UPDATE RESTRICT ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Combo (
    idItem BIGINT UNSIGNED NOT NULL,
    idCadena BIGINT UNSIGNED NOT NULL,
    tipo ENUM('PRODUCTO', 'COMBO') NOT NULL DEFAULT 'COMBO',
    PRIMARY KEY (idItem),
    UNIQUE KEY uq_combos_id_cadena (idItem, idCadena),
    CONSTRAINT chk_combos_tipo CHECK (tipo = 'COMBO'),
    CONSTRAINT fk_combos_item
        FOREIGN KEY (idItem, idCadena, tipo)
        REFERENCES Item (idItem, idCadena, tipo)
        ON UPDATE RESTRICT ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE ComboComponente (
    idCombo BIGINT UNSIGNED NOT NULL,
    idCadena BIGINT UNSIGNED NOT NULL,
    idProducto BIGINT UNSIGNED NOT NULL,
    cantidad SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (idCombo, idProducto),
    CONSTRAINT chk_combo_componentes_cantidad CHECK (cantidad > 0),
    CONSTRAINT fk_combo_componentes_combo
        FOREIGN KEY (idCombo, idCadena)
        REFERENCES Combo (idItem, idCadena)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_combo_componentes_producto
        FOREIGN KEY (idProducto, idCadena)
        REFERENCES Producto (idItem, idCadena)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Pedido (
    idPedido BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    idCliente BIGINT UNSIGNED NOT NULL,
    idCadena BIGINT UNSIGNED NOT NULL,
    estado ENUM('CONFIRMADO', 'CANCELADO') NOT NULL DEFAULT 'CONFIRMADO',
    total DECIMAL(12, 2) NOT NULL,
    Creado TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idPedido),
    UNIQUE KEY uq_pedidos_id_cadena (idPedido, idCadena),
    KEY ix_pedidos_cliente_fecha (idCliente, Creado),
    CONSTRAINT chk_pedidos_total CHECK (total >= 0),
    CONSTRAINT fk_pedidos_cliente
        FOREIGN KEY (idCliente) REFERENCES Cliente (idCliente)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_pedidos_cadena
        FOREIGN KEY (idCadena) REFERENCES Cadena (idCadena)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE PedidoLinea (
    idLinea BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    idPedido BIGINT UNSIGNED NOT NULL,
    idCadena BIGINT UNSIGNED NOT NULL,
    idItem BIGINT UNSIGNED NOT NULL,
    tipoItem ENUM('PRODUCTO', 'COMBO') NOT NULL,
    nombreItem VARCHAR(160) NOT NULL,
    cantidad SMALLINT UNSIGNED NOT NULL,
    precioUnitario DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (idLinea),
    KEY ix_pedido_lineas_pedido (idPedido),
    CONSTRAINT chk_pedido_lineas_cantidad CHECK (cantidad > 0),
    CONSTRAINT chk_pedido_lineas_precio CHECK (precioUnitario > 0),
    CONSTRAINT fk_pedido_lineas_pedido
        FOREIGN KEY (idPedido, idCadena)
        REFERENCES Pedido (idPedido, idCadena)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_pedido_lineas_item
        FOREIGN KEY (idItem, idCadena, tipoItem)
        REFERENCES Item (idItem, idCadena, tipo)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;
