CREATE DATABASE SHIPPER_DATABASE;
USE SHIPPER_DATABASE;

CREATE TABLE shippers(
	shipper_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(20) NOT NULL,
    phone_number VARCHAR(15) UNIQUE,
    license_type VARCHAR(20) NOT NULL,
    rating_score DECIMAl(10,2) CHECK(rating_score >= 0 AND rating_score <= 5) DEFAULT 5.0
);

CREATE TABLE vehicle_details(
	vehicle_id INT PRIMARY KEY AUTO_INCREMENT,
    shipper_id INT,
    license_plate VARCHAR(20) UNIQUE,
    vehicle_type ENUM('Tải','Xe máy','Container'),
    max_payload INT CHECK(max_payload >0),
    
    FOREIGN KEY (shipper_id) REFERENCES shippers(shipper_id)
    
);

CREATE TABLE shipments(
	shipment_id INT PRIMARY KEY AUTO_INCREMENT,
    goods_name VARCHAR(50),
    actual_weight INT CHECK(actual_weight > 0),
    goods_value INT,
    shipment_status ENUM('In Transit','Delivered','Returned')
);

CREATE TABLE delivery_orders(
	order_id INT PRIMARY KEY AUTO_INCREMENT,
    shipment_id INT,
    shipper_id INT,
    dispatch_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    shipping_fee INT,
    order_status ENUM('Pending','Processing','Finished'),
	FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id),
    FOREIGN KEY (shipper_id) REFERENCES shippers(shipper_id)
);

-- 1
INSERT INTO shippers(shipper_id, full_name, phone_number, license_type, rating_score) VALUES
(1, 'Nguyen Van An', '0901234567', 'C', 4.8), 
(2, 'Tran Thi Binh', '0912345678', 'A2', 5.0), 
(3, 'Le Hoang Nam', '0983456789', 'FC', 4.2), 
(4, 'Pham Minh Duc', '0354567890', 'B2', 4.9), 
(5, 'Hoang Quoc Viet', '0775678901', 'C', 4.7);


INSERT INTO vehicle_details(vehicle_id, shipper_id, license_plate, vehicle_type, max_payload) VALUES
(101, 1, '29C-123.45', 'Tải', 3500),
(102, 2, '59A-888.88', 'Xe máy', 500),
(103, 3, '15R-999.99', 'Container', 32000),
(104, 4, '30F-111.22', 'Tải', 1500),
(105, 5, '43C-444.55', 'Tải', 5000);

INSERT INTO shipments(shipment_id, goods_name, actual_weight, goods_value, shipment_status) VALUES
(5001, 'Smart TV Samsung 55 inch', 25.5, 15000000, 'In Transit'),
(5002, 'Laptop Dell XpS', 2.0, 35000000, 'Delivered'),
(5003, 'May nen khi cong nghiep', 450.0, 120000000, 'In Transit'),
(5004, 'Thung trai cay nhap khau', 15.0, 2500000, 'Returned'),
(5005, 'May giat LG Inverter', 70.0, 9500000, 'In Transit'),
(5006, 'May moc demo', 99.0, 200000, 'Returned');

INSERT INTO delivery_orders(order_id, shipment_id, shipper_id, dispatch_time, shipping_fee, order_status) VALUES
(9001, 5001, 1, '2024-05-20 08:00:00', 2000000, 'Processing'),
(9002, 5002, 2, '2024-05-20 09:30:00', 3500000, 'Finished'),
(9003, 5003, 3, '2024-05-20 10:15:00', 2500000, 'Processing'),
(9004, 5004, 4, '2024-05-21 07:00:00', 1500000, 'Finished'),
(9005, 5005, 5, '2024-05-21 08:45:00', 2500000, 'Pending');


-- 2

UPDATE delivery_orders
SET shipping_fee = shipping_fee + 150000;


-- 3

DELETE shipments
FROM shipments
WHERE shipment_status = 'Returned';

-- III
-- 1
SELECT license_plate, vehicle_type, max_payload
FROM vehicle_details
WHERE max_payload > 5000 OR (vehicle_type = 'Container' AND max_payload < 2000);

-- 2
SELECT full_name, phone_number
FROM shippers
WHERE (rating_score BETWEEN 4.5 AND 5.0) AND phone_number LIKE '090%';

-- 3
SELECT *
FROM shipments
ORDER BY goods_value DESC
LIMIT 2 OFFSET 2;
-- IV
-- 1
SELECT s.full_name, d.shipment_id, ss.goods_name, date(d.dispatch_time)
FROM delivery_orders d
JOIN shippers s ON d.shipper_id = s.shipper_id
JOIN shipments ss ON d.shipment_id = ss.shipment_id;

-- 2
SELECT s.shipper_id, s.full_name, SUM(d.shipping_fee) AS 'TONG PHI VAN CHUYEN'
FROM delivery_orders d
JOIN shippers s ON d.shipper_id = s.shipper_id
GROUP BY s.shipper_id
HAVING SUM(d.shipping_fee) > 3000000;

-- 3
SELECT shipper_id, full_name, rating_score
FROM shippers 
WHERE rating_score >= 5.0;

-- V
-- 1
CREATE INDEX idx_shipment_value ON shipments(goods_value, shipment_status);

-- 2
CREATE VIEW vw_driver_performance ON shipments(goods_value, shipment_status);

-- VI
-- 1
DELIMITER //
CREATE TRIGGER trg_update_driver_rating
AFTER INSERT ON shippers
FOR EACH ROW
BEGIN 
	DECLARE current_order_status ENUM('Pending','Processing','Finished');
    
    SELECT order_status INTO current_order_status
    FROM delivery_orders
    WHERE shipper_id = new.shipper_id;
    
    IF new.rating_score > 5.0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'rating score da max';
    END IF;
    
	IF current_order_status = 'Finished' THEN
		UPDATE shippers
        SET rating_score = rating_score + 0.1
        WHERE shipper_id = new.shipper_id;
	END IF;

END//
DELIMITER ;

-- VII
-- 1
DELIMITER //

CREATE PROCEDURE  sp_check_payload_status(
IN p_vehicle_id INT,
IN p_real_payload INT, 
OUT p_message TEXT
)
BEGIN
	DECLARE current_max_payload INT;
    SELECT max_payload INTO current_max_payload
    FROM vehicle_details
    WHERE vehicle_id = p_vehicle_id;
    
    IF p_real_payload > current_max_payload THEN
    SET p_message = 'QUA TAI';
    END IF;
    
    IF p_real_payload = current_max_payload THEN
    SET p_message = 'DAY TAI';
    END IF;
    
    IF p_real_payload < current_max_payload THEN
    SET p_message = 'AN TOAN';
    END IF;
    
	IF p_real_payload IS NULL OR current_max_payload IS NULL THEN
		SET p_message = 'Chua co du lieu';
    END IF;
END //
DELIMITER ;

