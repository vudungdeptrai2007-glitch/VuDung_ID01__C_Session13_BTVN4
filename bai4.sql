-- Phân tích kỹ thuật
-- Hệ thống cần kiểm tra trùng lịch cho bác sĩ
-- ở cả 2 thao tác:
-- INSERT lịch mới
-- UPDATE dời lịch c
-- Vì vậy cần tạo 2 trigger:
-- BEFORE INSERT
-- BEFORE UPDATE
-- Dùng BEFORE để chặn dữ liệu sai
-- trước khi ghi vào database.
-- Logic kiểm tra:
-- Nếu đã tồn tại lịch khám:
-- cùng doctor_id
-- cùng appointment_date
-- và status khác 'Cancelled'
-- thì báo lỗi.
-- Ngoại lệ 1:
-- status = 'Cancelled'
-- được xem là khung giờ trống
-- nên không tính là trùng lịch.
-- Ngoại lệ 2:
-- Khi UPDATE chính bản ghi đó
-- phải loại trừ chính nó ra
-- bằng điều kiện:
-- appointment_id <> NEW.appointment_id

-- Xóa trigger cũ nếu có

DROP TRIGGER IF EXISTS PreventDoubleBooking_Insert;
DROP TRIGGER IF EXISTS PreventDoubleBooking_Update;


DELIMITER //

CREATE TRIGGER PreventDoubleBooking_Insert
BEFORE INSERT ON Appointments
FOR EACH ROW
BEGIN


    IF EXISTS
    (
        SELECT *
        FROM Appointments
        WHERE doctor_id = NEW.doctor_id
        AND appointment_date = NEW.appointment_date
        AND status <> 'Cancelled'
    )

    THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Bac si da co lich hen vao khung gio nay';

    END IF;

END //

DELIMITER ;

DELIMITER //

CREATE TRIGGER PreventDoubleBooking_Update
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN

    IF EXISTS
    (
        SELECT *
        FROM Appointments
        WHERE doctor_id = NEW.doctor_id
        AND appointment_date = NEW.appointment_date
        AND status <> 'Cancelled'
        AND appointment_id <> NEW.appointment_id
    )

    THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Bac si da co lich hen vao khung gio nay';

    END IF;

END //

DELIMITER ;

-- 1. Lịch mới đưa vào khung giờ trống
-- Thành công

INSERT INTO Appointments
(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES
(
    201,
    1,
    2,
    '2026-06-01 08:00:00',
    'Pending'
);

-- 2. Lịch mới đưa vào khung giờ đã có Pending
-- Bị chặn

INSERT INTO Appointments
(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES
(
    202,
    2,
    2,
    '2026-06-01 08:00:00',
    'Pending'
);



-- 3. Lịch mới đưa vào khung giờ có Cancelled
-- Thành công

-- Giả sử đã có lịch bị hủy

INSERT INTO Appointments
(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES
(
    203,
    3,
    5,
    '2026-06-02 09:00:00',
    'Cancelled'
);

-- Thêm lịch mới cùng giờ

INSERT INTO Appointments
(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES
(
    204,
    4,
    5,
    '2026-06-02 09:00:00',
    'Pending'
);



-- 4. Cập nhật trạng thái Pending -> Completed
-- Thành công

UPDATE Appointments
SET status = 'Completed'
WHERE appointment_id = 201;