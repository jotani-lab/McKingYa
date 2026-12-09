INSERT INTO Cliente (idCliente, nombre, activo) VALUES
    (1001, 'Ana Demo', TRUE),
    (1002, 'Luis Demo', TRUE);

INSERT INTO Cadena (idCadena, nombre, descripcion, activa) VALUES
    (1, 'McKingYa Centro', 'Cadena ficticia para pruebas del proyecto', TRUE),
    (2, 'McKingYa Costanera', 'Segunda cadena ficticia para pruebas', TRUE);

INSERT INTO Categoria (idCategoria, idCadena, nombre, tipo, activa) VALUES
    (1, 1, 'Hamburguesas', 'PRODUCTO', TRUE),
    (2, 1, 'Bebidas', 'PRODUCTO', TRUE),
    (3, 1, 'Combos', 'COMBO', TRUE),
    (4, 2, 'Hamburguesas', 'PRODUCTO', TRUE),
    (5, 2, 'Bebidas', 'PRODUCTO', TRUE),
    (6, 2, 'Combos', 'COMBO', TRUE);

INSERT INTO Item (
    idItem, idCadena, idCategoria, tipo, nombre, descripcion, precio, activo
) VALUES
    (10001, 1, 1, 'PRODUCTO', 'Hamburguesa Clásica', 'Hamburguesa de carne y queso', 2500.00, TRUE),
    (10002, 1, 1, 'PRODUCTO', 'Papas Fritas', 'Porción mediana', 1100.00, TRUE),
    (10003, 1, 2, 'PRODUCTO', 'Limonada', 'Vaso de limonada', 900.00, TRUE),
    (10004, 1, 2, 'PRODUCTO', 'Agua sin gas', 'Botella individual', 700.00, TRUE),
    (10101, 1, 3, 'COMBO', 'Combo Clásico', 'Hamburguesa clásica con papas', 3200.00, TRUE),
    (10102, 1, 3, 'COMBO', 'Combo Completo', 'Hamburguesa, papas y limonada', 4200.00, TRUE),
    (20001, 2, 4, 'PRODUCTO', 'Hamburguesa BBQ', 'Hamburguesa con salsa BBQ', 2900.00, TRUE),
    (20002, 2, 4, 'PRODUCTO', 'Papas Rústicas', 'Porción de papas rústicas', 1300.00, TRUE),
    (20003, 2, 5, 'PRODUCTO', 'Gaseosa', 'Vaso de gaseosa', 800.00, TRUE),
    (20101, 2, 6, 'COMBO', 'Combo BBQ', 'Hamburguesa BBQ y papas rústicas', 3600.00, TRUE);

INSERT INTO Producto (idItem, idCadena) VALUES
    (10001, 1),
    (10002, 1),
    (10003, 1),
    (10004, 1),
    (20001, 2),
    (20002, 2),
    (20003, 2);

INSERT INTO Combo (idItem, idCadena) VALUES
    (10101, 1),
    (10102, 1),
    (20101, 2);

INSERT INTO ComboComponente (idCombo, idCadena, idProducto, cantidad) VALUES
    (10101, 1, 10001, 1),
    (10101, 1, 10002, 1),
    (10102, 1, 10001, 1),
    (10102, 1, 10002, 1),
    (10102, 1, 10003, 1),
    (20101, 2, 20001, 1),
    (20101, 2, 20002, 1);
