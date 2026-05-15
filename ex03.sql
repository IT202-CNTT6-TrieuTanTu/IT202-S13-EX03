
CREATE TABLE IF NOT EXISTS Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(10, 2),
    new_price DECIMAL(10, 2),
    change_type VARCHAR(20),
    price_diff DECIMAL(10, 2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


DELIMITER //
DROP TRIGGER IF EXISTS trg_After_Medicine_Price_Change //

CREATE TRIGGER trg_After_Medicine_Price_Change
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- TRƯỜNG HỢP 1: Chặn giá không hợp lệ (Số âm hoặc bằng 0)
    IF NEW.unit_price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
        
    -- TRƯỜNG HỢP 2: Chỉ xử lý khi GIÁ THỰC SỰ THAY ĐỔI (Tránh log rác)
    ELSEIF NEW.unit_price <> OLD.unit_price THEN
        
        -- Nếu TĂNG GIÁ
        IF NEW.unit_price > OLD.unit_price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, change_type, price_diff)
            VALUES (OLD.medicine_id, OLD.unit_price, NEW.unit_price, 'TĂNG GIÁ', (NEW.unit_price - OLD.unit_price));
            
        -- Nếu GIẢM GIÁ
        ELSEIF NEW.unit_price < OLD.unit_price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, change_type, price_diff)
            VALUES (OLD.medicine_id, OLD.unit_price, NEW.unit_price, 'GIẢM GIÁ', (OLD.unit_price - NEW.unit_price));
        END IF;
        
    END IF;
END //

DELIMITER ;




-- Giả sử thuốc mã ID = 1 đang có giá gốc là một số dương bất kỳ

-- TEST 1: Tăng giá hợp lệ (Hệ thống sẽ ghi log 'TĂNG GIÁ')
UPDATE Medicines SET unit_price = unit_price + 10000 WHERE medicine_id = 1;

-- TEST 2: Giảm giá hợp lệ (Hệ thống sẽ ghi log 'GIẢM GIÁ')
UPDATE Medicines SET unit_price = unit_price - 5000 WHERE medicine_id = 1;

-- TEST 3: Cập nhật thông tin khác, GIÁ KHÔNG ĐỔI (Không sinh log rác)
UPDATE Medicines SET stock_quantity = stock_quantity + 10 WHERE medicine_id = 1;

-- TEST 4: Chặn giá âm (Hệ thống sẽ báo lỗi và không cho cập nhật)
-- UPDATE Medicines SET unit_price = -100 WHERE medicine_id = 1;

-- XEM KẾT QUẢ ĐÃ LƯU TRONG LOG
SELECT * FROM Price_Changes_Log;