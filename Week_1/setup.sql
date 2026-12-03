DROP TABLE IF EXISTS inventory;

CREATE TABLE inventory (
    item_id    INT  PRIMARY KEY,
    item_name  TEXT NOT NULL,
    stock      INT  NOT NULL CHECK (stock >= 0)
);

INSERT INTO inventory (item_id, item_name, stock) VALUES
    (1, 'Keyboard', 100),
    (2, 'Mouse',     80),
    (3, 'Monitor',   60),
    (4, 'Webcam',    40),
    (5, 'Headset',   20);

-- Verify
SELECT * FROM inventory ORDER BY item_id;








