BEGIN;
-- CreateEnum
CREATE TYPE "BookingStatus" AS ENUM ('confirmed', 'cancelled');

-- CreateEnum
CREATE TYPE "ScheduleStatus" AS ENUM ('planned', 'completed', 'cancelled');

-- CreateEnum
CREATE TYPE "EquipmentCondition" AS ENUM ('new', 'good', 'worn', 'defective');

-- CreateEnum
CREATE TYPE "AllocationType" AS ENUM ('rental', 'assignment', 'maintenance');

-- CreateEnum
CREATE TYPE "AllocationStatus" AS ENUM ('active', 'cancelled', 'completed');

-- CreateTable
CREATE TABLE "customers" (
    "id" SERIAL NOT NULL,
    "first_name" TEXT NOT NULL,
    "last_name" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "phone" TEXT,
    "birth_date" DATE,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "customers_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "instructors" (
    "id" SERIAL NOT NULL,
    "first_name" TEXT NOT NULL,
    "last_name" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,

    CONSTRAINT "instructors_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "certifications" (
    "id" SERIAL NOT NULL,
    "name" TEXT NOT NULL,
    "organization" TEXT NOT NULL,
    "description" TEXT,

    CONSTRAINT "certifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "customer_certifications" (
    "id" SERIAL NOT NULL,
    "customer_id" INTEGER NOT NULL,
    "certification_id" INTEGER NOT NULL,
    "certificate_number" TEXT NOT NULL,
    "issued_at" DATE NOT NULL,
    "expires_at" DATE,

    CONSTRAINT "customer_certifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "instructor_certifications" (
    "id" SERIAL NOT NULL,
    "instructor_id" INTEGER NOT NULL,
    "certification_id" INTEGER NOT NULL,
    "certificate_number" TEXT NOT NULL,
    "issued_at" DATE NOT NULL,
    "expires_at" DATE,

    CONSTRAINT "instructor_certifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "courses" (
    "id" SERIAL NOT NULL,
    "name" TEXT NOT NULL,
    "description" TEXT,
    "price" DECIMAL(10,2) NOT NULL,
    "duration_days" INTEGER NOT NULL,
    "required_certification_id" INTEGER,

    CONSTRAINT "courses_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "course_sessions" (
    "id" SERIAL NOT NULL,
    "course_id" INTEGER NOT NULL,
    "instructor_id" INTEGER NOT NULL,
    "start_at" TIMESTAMPTZ(3) NOT NULL,
    "end_at" TIMESTAMPTZ(3) NOT NULL,
    "max_participants" INTEGER NOT NULL,
    "status" "ScheduleStatus" NOT NULL DEFAULT 'planned',

    CONSTRAINT "course_sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "dive_sites" (
    "id" SERIAL NOT NULL,
    "name" TEXT NOT NULL,
    "location" TEXT NOT NULL,
    "max_depth_meters" INTEGER NOT NULL,
    "description" TEXT,
    "required_certification_id" INTEGER,

    CONSTRAINT "dive_sites_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "dive_trips" (
    "id" SERIAL NOT NULL,
    "site_id" INTEGER NOT NULL,
    "instructor_id" INTEGER NOT NULL,
    "start_at" TIMESTAMPTZ(3) NOT NULL,
    "end_at" TIMESTAMPTZ(3) NOT NULL,
    "max_participants" INTEGER NOT NULL,
    "price" DECIMAL(10,2) NOT NULL,
    "status" "ScheduleStatus" NOT NULL DEFAULT 'planned',

    CONSTRAINT "dive_trips_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "bookings" (
    "id" SERIAL NOT NULL,
    "customer_id" INTEGER NOT NULL,
    "session_id" INTEGER,
    "trip_id" INTEGER,
    "booked_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "booking_status" "BookingStatus" NOT NULL DEFAULT 'confirmed',
    "passed_at" TIMESTAMPTZ(3),

    CONSTRAINT "bookings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "equipment" (
    "id" SERIAL NOT NULL,
    "inventory_number" TEXT NOT NULL,
    "equipment_type" TEXT NOT NULL,
    "manufacturer" TEXT,
    "model" TEXT,
    "size" TEXT,
    "condition" "EquipmentCondition" NOT NULL DEFAULT 'good',
    "purchased_at" DATE,
    "retired_at" DATE,

    CONSTRAINT "equipment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "equipment_allocations" (
    "id" SERIAL NOT NULL,
    "equipment_id" INTEGER NOT NULL,
    "start_at" TIMESTAMPTZ(3) NOT NULL,
    "end_at" TIMESTAMPTZ(3) NOT NULL,
    "allocation_type" "AllocationType" NOT NULL,
    "status" "AllocationStatus" NOT NULL DEFAULT 'active',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "equipment_allocations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "equipment_rentals" (
    "id" SERIAL NOT NULL,
    "allocation_id" INTEGER NOT NULL,
    "allocation_type" "AllocationType" NOT NULL DEFAULT 'rental',
    "customer_id" INTEGER NOT NULL,
    "price" DECIMAL(10,2) NOT NULL,
    "returned_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "equipment_rentals_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "equipment_assignments" (
    "id" SERIAL NOT NULL,
    "allocation_id" INTEGER NOT NULL,
    "allocation_type" "AllocationType" NOT NULL DEFAULT 'assignment',
    "booking_id" INTEGER NOT NULL,
    "returned_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "equipment_assignments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "equipment_maintenance" (
    "id" SERIAL NOT NULL,
    "allocation_id" INTEGER NOT NULL,
    "allocation_type" "AllocationType" NOT NULL DEFAULT 'maintenance',
    "description" TEXT NOT NULL,
    "cost" DECIMAL(10,2) NOT NULL,
    "next_maintenance" DATE,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "equipment_maintenance_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "invoices" (
    "id" SERIAL NOT NULL,
    "customer_id" INTEGER NOT NULL,
    "booking_id" INTEGER,
    "rental_id" INTEGER,
    "invoice_number" TEXT NOT NULL,
    "total_amount" DECIMAL(10,2) NOT NULL,
    "issued_at" DATE NOT NULL DEFAULT CURRENT_DATE,
    "due_at" DATE NOT NULL,
    "paid_at" TIMESTAMPTZ(3),

    CONSTRAINT "invoices_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "customers_email_key" ON "customers"("email");

-- CreateIndex
CREATE UNIQUE INDEX "instructors_email_key" ON "instructors"("email");

-- CreateIndex
CREATE UNIQUE INDEX "certifications_name_organization_key" ON "certifications"("name", "organization");

-- CreateIndex
CREATE INDEX "customer_certifications_customer_id_certification_id_idx" ON "customer_certifications"("customer_id", "certification_id");

-- CreateIndex
CREATE UNIQUE INDEX "customer_certifications_certification_id_certificate_number_key" ON "customer_certifications"("certification_id", "certificate_number");

-- CreateIndex
CREATE INDEX "instructor_certifications_instructor_id_certification_id_idx" ON "instructor_certifications"("instructor_id", "certification_id");

-- CreateIndex
CREATE UNIQUE INDEX "instructor_certifications_certification_id_certificate_numb_key" ON "instructor_certifications"("certification_id", "certificate_number");

-- CreateIndex
CREATE INDEX "courses_required_certification_id_idx" ON "courses"("required_certification_id");

-- CreateIndex
CREATE INDEX "course_sessions_course_id_idx" ON "course_sessions"("course_id");

-- CreateIndex
CREATE INDEX "course_sessions_instructor_id_start_at_idx" ON "course_sessions"("instructor_id", "start_at");

-- CreateIndex
CREATE INDEX "dive_sites_required_certification_id_idx" ON "dive_sites"("required_certification_id");

-- CreateIndex
CREATE INDEX "dive_trips_site_id_idx" ON "dive_trips"("site_id");

-- CreateIndex
CREATE INDEX "dive_trips_instructor_id_start_at_idx" ON "dive_trips"("instructor_id", "start_at");

-- CreateIndex
CREATE INDEX "bookings_session_id_idx" ON "bookings"("session_id");

-- CreateIndex
CREATE INDEX "bookings_trip_id_idx" ON "bookings"("trip_id");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_inventory_number_key" ON "equipment"("inventory_number");

-- CreateIndex
CREATE INDEX "equipment_equipment_type_retired_at_idx" ON "equipment"("equipment_type", "retired_at");

-- CreateIndex
CREATE INDEX "equipment_allocations_equipment_id_idx" ON "equipment_allocations"("equipment_id");

-- CreateIndex
CREATE INDEX "equipment_allocations_start_at_end_at_idx" ON "equipment_allocations"("start_at", "end_at");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_allocations_id_allocation_type_key" ON "equipment_allocations"("id", "allocation_type");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_rentals_allocation_id_key" ON "equipment_rentals"("allocation_id");

-- CreateIndex
CREATE INDEX "equipment_rentals_customer_id_idx" ON "equipment_rentals"("customer_id");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_rentals_allocation_id_allocation_type_key" ON "equipment_rentals"("allocation_id", "allocation_type");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_assignments_allocation_id_key" ON "equipment_assignments"("allocation_id");

-- CreateIndex
CREATE INDEX "equipment_assignments_booking_id_idx" ON "equipment_assignments"("booking_id");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_assignments_allocation_id_allocation_type_key" ON "equipment_assignments"("allocation_id", "allocation_type");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_maintenance_allocation_id_key" ON "equipment_maintenance"("allocation_id");

-- CreateIndex
CREATE UNIQUE INDEX "equipment_maintenance_allocation_id_allocation_type_key" ON "equipment_maintenance"("allocation_id", "allocation_type");

-- CreateIndex
CREATE UNIQUE INDEX "invoices_booking_id_key" ON "invoices"("booking_id");

-- CreateIndex
CREATE UNIQUE INDEX "invoices_rental_id_key" ON "invoices"("rental_id");

-- CreateIndex
CREATE UNIQUE INDEX "invoices_invoice_number_key" ON "invoices"("invoice_number");

-- CreateIndex
CREATE INDEX "invoices_customer_id_idx" ON "invoices"("customer_id");

-- CreateIndex
CREATE INDEX "invoices_booking_id_idx" ON "invoices"("booking_id");

-- CreateIndex
CREATE INDEX "invoices_rental_id_idx" ON "invoices"("rental_id");

-- CreateIndex
CREATE INDEX "invoices_paid_at_due_at_idx" ON "invoices"("paid_at", "due_at");

-- AddForeignKey
ALTER TABLE "customer_certifications" ADD CONSTRAINT "customer_certifications_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "customers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "customer_certifications" ADD CONSTRAINT "customer_certifications_certification_id_fkey" FOREIGN KEY ("certification_id") REFERENCES "certifications"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "instructor_certifications" ADD CONSTRAINT "instructor_certifications_instructor_id_fkey" FOREIGN KEY ("instructor_id") REFERENCES "instructors"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "instructor_certifications" ADD CONSTRAINT "instructor_certifications_certification_id_fkey" FOREIGN KEY ("certification_id") REFERENCES "certifications"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "courses" ADD CONSTRAINT "courses_required_certification_id_fkey" FOREIGN KEY ("required_certification_id") REFERENCES "certifications"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "course_sessions" ADD CONSTRAINT "course_sessions_course_id_fkey" FOREIGN KEY ("course_id") REFERENCES "courses"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "course_sessions" ADD CONSTRAINT "course_sessions_instructor_id_fkey" FOREIGN KEY ("instructor_id") REFERENCES "instructors"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dive_sites" ADD CONSTRAINT "dive_sites_required_certification_id_fkey" FOREIGN KEY ("required_certification_id") REFERENCES "certifications"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dive_trips" ADD CONSTRAINT "dive_trips_site_id_fkey" FOREIGN KEY ("site_id") REFERENCES "dive_sites"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dive_trips" ADD CONSTRAINT "dive_trips_instructor_id_fkey" FOREIGN KEY ("instructor_id") REFERENCES "instructors"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bookings" ADD CONSTRAINT "bookings_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "customers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bookings" ADD CONSTRAINT "bookings_session_id_fkey" FOREIGN KEY ("session_id") REFERENCES "course_sessions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bookings" ADD CONSTRAINT "bookings_trip_id_fkey" FOREIGN KEY ("trip_id") REFERENCES "dive_trips"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "equipment_allocations" ADD CONSTRAINT "equipment_allocations_equipment_id_fkey" FOREIGN KEY ("equipment_id") REFERENCES "equipment"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "equipment_rentals" ADD CONSTRAINT "equipment_rentals_allocation_id_allocation_type_fkey" FOREIGN KEY ("allocation_id", "allocation_type") REFERENCES "equipment_allocations"("id", "allocation_type") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "equipment_rentals" ADD CONSTRAINT "equipment_rentals_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "customers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "equipment_assignments" ADD CONSTRAINT "equipment_assignments_allocation_id_allocation_type_fkey" FOREIGN KEY ("allocation_id", "allocation_type") REFERENCES "equipment_allocations"("id", "allocation_type") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "equipment_assignments" ADD CONSTRAINT "equipment_assignments_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "equipment_maintenance" ADD CONSTRAINT "equipment_maintenance_allocation_id_allocation_type_fkey" FOREIGN KEY ("allocation_id", "allocation_type") REFERENCES "equipment_allocations"("id", "allocation_type") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "invoices" ADD CONSTRAINT "invoices_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "customers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "invoices" ADD CONSTRAINT "invoices_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "invoices" ADD CONSTRAINT "invoices_rental_id_fkey" FOREIGN KEY ("rental_id") REFERENCES "equipment_rentals"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE UNIQUE INDEX "customers_email_lower_key"   ON "customers"   (lower("email"));
CREATE UNIQUE INDEX "instructors_email_lower_key" ON "instructors" (lower("email"));

ALTER TABLE "courses"
  ADD CONSTRAINT "courses_price_chk"    CHECK ("price" >= 0),
  ADD CONSTRAINT "courses_duration_chk" CHECK ("duration_days" > 0);

ALTER TABLE "course_sessions"
  ADD CONSTRAINT "course_sessions_time_chk"     CHECK ("end_at" > "start_at"),
  ADD CONSTRAINT "course_sessions_capacity_chk" CHECK ("max_participants" > 0);

ALTER TABLE "dive_sites"
  ADD CONSTRAINT "dive_sites_depth_chk" CHECK ("max_depth_meters" > 0);

ALTER TABLE "dive_trips"
  ADD CONSTRAINT "dive_trips_time_chk"     CHECK ("end_at" > "start_at"),
  ADD CONSTRAINT "dive_trips_capacity_chk" CHECK ("max_participants" > 0),
  ADD CONSTRAINT "dive_trips_price_chk"    CHECK ("price" >= 0);

ALTER TABLE "bookings"
  ADD CONSTRAINT "bookings_target_chk" CHECK (num_nonnulls("session_id", "trip_id") = 1),
  ADD CONSTRAINT "bookings_passed_chk" CHECK ("passed_at" IS NULL OR "session_id" IS NOT NULL);

ALTER TABLE "customer_certifications"
  ADD CONSTRAINT "customer_certifications_dates_chk"
  CHECK ("expires_at" IS NULL OR "expires_at" >= "issued_at");

ALTER TABLE "instructor_certifications"
  ADD CONSTRAINT "instructor_certifications_dates_chk"
  CHECK ("expires_at" IS NULL OR "expires_at" >= "issued_at");

ALTER TABLE "equipment_allocations"
  ADD CONSTRAINT "equipment_allocations_time_chk" CHECK ("end_at" > "start_at");

ALTER TABLE "equipment_rentals"
  ADD CONSTRAINT "equipment_rentals_type_chk"  CHECK ("allocation_type" = 'rental'),
  ADD CONSTRAINT "equipment_rentals_price_chk" CHECK ("price" >= 0);

ALTER TABLE "equipment_assignments"
  ADD CONSTRAINT "equipment_assignments_type_chk" CHECK ("allocation_type" = 'assignment');

ALTER TABLE "equipment_maintenance"
  ADD CONSTRAINT "equipment_maintenance_type_chk" CHECK ("allocation_type" = 'maintenance'),
  ADD CONSTRAINT "equipment_maintenance_cost_chk" CHECK ("cost" >= 0);

ALTER TABLE "invoices"
  ADD CONSTRAINT "invoices_total_chk"  CHECK ("total_amount" >= 0),
  ADD CONSTRAINT "invoices_dates_chk"  CHECK ("due_at" >= "issued_at"),
  ADD CONSTRAINT "invoices_number_chk" CHECK (length(btrim("invoice_number")) > 0),
  ADD CONSTRAINT "invoices_source_chk" CHECK (num_nonnulls("booking_id", "rental_id") = 1);

ALTER TABLE "equipment_allocations"
  ADD CONSTRAINT "equipment_allocations_no_overlap"
  EXCLUDE USING gist (
    "equipment_id" WITH =,
    tstzrange("start_at", "end_at", '[)') WITH &&
  ) WHERE ("status" <> 'cancelled');

ALTER TABLE "course_sessions"
  ADD CONSTRAINT "course_sessions_no_instructor_overlap"
  EXCLUDE USING gist (
    "instructor_id" WITH =,
    tstzrange("start_at", "end_at", '[)') WITH &&
  ) WHERE ("status" <> 'cancelled');

ALTER TABLE "dive_trips"
  ADD CONSTRAINT "dive_trips_no_instructor_overlap"
  EXCLUDE USING gist (
    "instructor_id" WITH =,
    tstzrange("start_at", "end_at", '[)') WITH &&
  ) WHERE ("status" <> 'cancelled');

ALTER TABLE "customer_certifications"
  ADD CONSTRAINT "customer_certifications_no_overlap"
  EXCLUDE USING gist (
    "customer_id" WITH =,
    "certification_id" WITH =,
    daterange("issued_at", COALESCE("expires_at" + 1, 'infinity'::date), '[)') WITH &&
  );

ALTER TABLE "instructor_certifications"
  ADD CONSTRAINT "instructor_certifications_no_overlap"
  EXCLUDE USING gist (
    "instructor_id" WITH =,
    "certification_id" WITH =,
    daterange("issued_at", COALESCE("expires_at" + 1, 'infinity'::date), '[)') WITH &&
  );

CREATE OR REPLACE FUNCTION public.enforce_booking_rules()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_start timestamptz;
  v_max   integer;
  v_req   integer;
  v_count integer;
  v_day   date;
BEGIN
  IF NEW.booking_status = 'cancelled' THEN
    RETURN NEW;
  END IF;

  IF NEW.session_id IS NOT NULL THEN
    SELECT cs.start_at, cs.max_participants, c.required_certification_id
      INTO v_start, v_max, v_req
    FROM public.course_sessions cs
    JOIN public.courses c ON c.id = cs.course_id
    WHERE cs.id = NEW.session_id
    FOR UPDATE OF cs;
  ELSIF NEW.trip_id IS NOT NULL THEN
    SELECT dt.start_at, dt.max_participants, ds.required_certification_id
      INTO v_start, v_max, v_req
    FROM public.dive_trips dt
    JOIN public.dive_sites ds ON ds.id = dt.site_id
    WHERE dt.id = NEW.trip_id
    FOR UPDATE OF dt;
  ELSE
    RETURN NEW;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.bookings b
  WHERE b.id <> COALESCE(NEW.id, -1)
    AND b.booking_status <> 'cancelled'
    AND ((NEW.session_id IS NOT NULL AND b.session_id = NEW.session_id)
      OR (NEW.trip_id    IS NOT NULL AND b.trip_id    = NEW.trip_id));

  IF v_count >= v_max THEN
    RAISE EXCEPTION 'Kapazität erreicht (max. % Teilnehmer)', v_max
      USING ERRCODE = '23514';
  END IF;

  IF v_req IS NOT NULL THEN
    v_day := (v_start AT TIME ZONE 'Europe/Berlin')::date;

    IF NOT EXISTS (
      SELECT 1
      FROM public.customer_certifications cc
      WHERE cc.customer_id = NEW.customer_id
        AND cc.certification_id = v_req
        AND cc.issued_at <= v_day
        AND (cc.expires_at IS NULL OR cc.expires_at >= v_day)
    ) THEN
      RAISE EXCEPTION 'Kunde % hat keine gültige Zertifizierung % am %',
        NEW.customer_id, v_req, v_day
        USING ERRCODE = '23514';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER bookings_rules
BEFORE INSERT OR UPDATE OF customer_id, session_id, trip_id, booking_status
ON public.bookings
FOR EACH ROW EXECUTE FUNCTION public.enforce_booking_rules();

CREATE OR REPLACE FUNCTION public.enforce_instructor_availability()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.status = 'cancelled' THEN
    RETURN NEW;
  END IF;

  PERFORM pg_advisory_xact_lock(hashtext('instructor_availability'), NEW.instructor_id);

  IF EXISTS (
    SELECT 1 FROM public.course_sessions cs
    WHERE cs.instructor_id = NEW.instructor_id
      AND cs.status <> 'cancelled'
      AND NOT (TG_TABLE_NAME = 'course_sessions' AND cs.id = NEW.id)
      AND tstzrange(cs.start_at, cs.end_at, '[)') && tstzrange(NEW.start_at, NEW.end_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.dive_trips dt
    WHERE dt.instructor_id = NEW.instructor_id
      AND dt.status <> 'cancelled'
      AND NOT (TG_TABLE_NAME = 'dive_trips' AND dt.id = NEW.id)
      AND tstzrange(dt.start_at, dt.end_at, '[)') && tstzrange(NEW.start_at, NEW.end_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Instructor % ist im Zeitraum bereits verplant', NEW.instructor_id
      USING ERRCODE = '23P01';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER course_sessions_instructor_availability
BEFORE INSERT OR UPDATE OF instructor_id, start_at, end_at, status
ON public.course_sessions
FOR EACH ROW EXECUTE FUNCTION public.enforce_instructor_availability();

CREATE TRIGGER dive_trips_instructor_availability
BEFORE INSERT OR UPDATE OF instructor_id, start_at, end_at, status
ON public.dive_trips
FOR EACH ROW EXECUTE FUNCTION public.enforce_instructor_availability();

CREATE OR REPLACE FUNCTION public.enforce_invoice_customer()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.booking_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.bookings b
    WHERE b.id = NEW.booking_id AND b.customer_id = NEW.customer_id
  ) THEN
    RAISE EXCEPTION 'Rechnungskunde passt nicht zur Buchung %', NEW.booking_id
      USING ERRCODE = '23514';
  END IF;

  IF NEW.rental_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.equipment_rentals r
    WHERE r.id = NEW.rental_id AND r.customer_id = NEW.customer_id
  ) THEN
    RAISE EXCEPTION 'Rechnungskunde passt nicht zur Miete %', NEW.rental_id
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER invoices_customer_check
BEFORE INSERT OR UPDATE OF customer_id, booking_id, rental_id
ON public.invoices
FOR EACH ROW EXECUTE FUNCTION public.enforce_invoice_customer();


CREATE OR REPLACE FUNCTION public.allocation_has_detail(p_id integer, p_type public."AllocationType")
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT CASE p_type
    WHEN 'rental' THEN EXISTS (
      SELECT 1 FROM public.equipment_rentals r WHERE r.allocation_id = p_id)
    WHEN 'assignment' THEN EXISTS (
      SELECT 1 FROM public.equipment_assignments a WHERE a.allocation_id = p_id)
    WHEN 'maintenance' THEN EXISTS (
      SELECT 1 FROM public.equipment_maintenance m WHERE m.allocation_id = p_id)
    ELSE false
  END;
$$;

CREATE OR REPLACE FUNCTION public.enforce_allocation_detail()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_type public."AllocationType";
BEGIN
  SELECT a.allocation_type INTO v_type
  FROM public.equipment_allocations a
  WHERE a.id = NEW.id;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  IF NOT public.allocation_has_detail(NEW.id, v_type) THEN
    RAISE EXCEPTION 'Allocation % (Typ %) hat keinen passenden Detail-Eintrag', NEW.id, v_type
      USING ERRCODE = '23514';
  END IF;

  RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER equipment_allocations_detail_required
AFTER INSERT OR UPDATE OF allocation_type
ON public.equipment_allocations
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION public.enforce_allocation_detail();

CREATE OR REPLACE FUNCTION public.enforce_detail_keeps_allocation_valid()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM public.equipment_allocations a
    WHERE a.id = OLD.allocation_id
      AND NOT public.allocation_has_detail(a.id, a.allocation_type)
  ) THEN
    RAISE EXCEPTION 'Allocation % würde ohne Detail-Eintrag zurückbleiben', OLD.allocation_id
      USING ERRCODE = '23514';
  END IF;

  RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER equipment_rentals_keep_allocation
AFTER DELETE OR UPDATE OF allocation_id
ON public.equipment_rentals
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION public.enforce_detail_keeps_allocation_valid();

CREATE CONSTRAINT TRIGGER equipment_assignments_keep_allocation
AFTER DELETE OR UPDATE OF allocation_id
ON public.equipment_assignments
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION public.enforce_detail_keeps_allocation_valid();

CREATE CONSTRAINT TRIGGER equipment_maintenance_keep_allocation
AFTER DELETE OR UPDATE OF allocation_id
ON public.equipment_maintenance
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION public.enforce_detail_keeps_allocation_valid();

ALTER TABLE "customers"                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE "instructors"               ENABLE ROW LEVEL SECURITY;
ALTER TABLE "certifications"            ENABLE ROW LEVEL SECURITY;
ALTER TABLE "customer_certifications"   ENABLE ROW LEVEL SECURITY;
ALTER TABLE "instructor_certifications" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "courses"                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE "course_sessions"           ENABLE ROW LEVEL SECURITY;
ALTER TABLE "dive_sites"                ENABLE ROW LEVEL SECURITY;
ALTER TABLE "dive_trips"                ENABLE ROW LEVEL SECURITY;
ALTER TABLE "bookings"                  ENABLE ROW LEVEL SECURITY;
ALTER TABLE "equipment"                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE "equipment_allocations"     ENABLE ROW LEVEL SECURITY;
ALTER TABLE "equipment_rentals"         ENABLE ROW LEVEL SECURITY;
ALTER TABLE "equipment_assignments"     ENABLE ROW LEVEL SECURITY;
ALTER TABLE "equipment_maintenance"     ENABLE ROW LEVEL SECURITY;
ALTER TABLE "invoices"                  ENABLE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX "bookings_active_session_key" ON "bookings"("customer_id", "session_id")
  WHERE "booking_status" <> 'cancelled';

CREATE UNIQUE INDEX "bookings_active_trip_key" ON "bookings"("customer_id", "trip_id")
  WHERE "booking_status" <> 'cancelled';

COMMIT;
