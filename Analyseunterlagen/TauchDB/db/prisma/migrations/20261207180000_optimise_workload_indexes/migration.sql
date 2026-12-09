BEGIN;

-- Q1: Vollhistorie eines Kunden, neueste Buchungen zuerst.
CREATE INDEX "bookings_customer_booked_at_id_idx"
  ON "bookings"("customer_id", "booked_at" DESC, "id" DESC);

-- Q4: nur unbezahlte Rechnungen, passend zu ORDER BY due_at, id LIMIT 100.
CREATE INDEX "invoices_unpaid_due_at_id_idx"
  ON "invoices"("due_at", "id")
  WHERE "paid_at" IS NULL;

-- Die UNIQUE-Pendants auf denselben Spalten bleiben bestehen.
DROP INDEX "invoices_booking_id_idx";
DROP INDEX "invoices_rental_id_idx";

COMMIT;
