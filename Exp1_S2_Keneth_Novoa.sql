-- ============================================================
-- BLOQUE PL/SQL ANONIMO
-- SUMATIVA SEMANA 2 - PRY2206
-- PROCESO: GENERACION DE USUARIOS Y CLAVES DE EMPLEADOS
-- ============================================================
-- VARIABLE BIND PARA FECHA DE PROCESO
VARIABLE v_fecha_proceso VARCHAR2(10);
EXEC :v_fecha_proceso := TO_CHAR(SYSDATE,'MMYYYY');

DECLARE
    -- ========================================================
    -- VARIABLES ESCALARES
    -- ========================================================
    v_id_emp            empleado.id_emp%TYPE;
    v_run               empleado.numrun_emp%TYPE;
    v_dv                empleado.dvrun_emp%TYPE;
    v_nombre            empleado.pnombre_emp%TYPE;
    v_apellido          empleado.appaterno_emp%TYPE;
    v_fecha_nac         empleado.fecha_nac%TYPE;
    v_fecha_contrato    empleado.fecha_contrato%TYPE;
    v_sueldo            empleado.sueldo_base%TYPE;
    v_estado_civil      estado_civil.nombre_estado_civil%TYPE;

    -- VARIABLES DE PROCESO
    v_usuario           VARCHAR2(50);
    v_clave             VARCHAR2(50);
    v_anios_servicio    NUMBER;
    v_contador          NUMBER := 0;
    v_total_emp         NUMBER;

BEGIN
    -- ========================================================
    -- TRUNCAR TABLA RESULTANTE (SQL DINAMICO)
    -- ========================================================
    EXECUTE IMMEDIATE 'TRUNCATE TABLE usuario_clave';

    -- ========================================================
    -- TOTAL DE EMPLEADOS
    -- ========================================================
    SELECT COUNT(*)
    INTO v_total_emp
    FROM empleado;

    -- ========================================================
    -- CICLO DE PROCESAMIENTO
    -- ========================================================
    FOR r IN (
        SELECT e.id_emp,
               e.numrun_emp,
               e.dvrun_emp,
               e.pnombre_emp,
               e.appaterno_emp,
               e.fecha_nac,
               e.fecha_contrato,
               e.sueldo_base,
               ec.nombre_estado_civil
        FROM empleado e
        JOIN estado_civil ec ON e.id_estado_civil = ec.id_estado_civil
        ORDER BY e.id_emp
    ) LOOP

        -- ASIGNACION
        v_id_emp         := r.id_emp;
        v_run            := r.numrun_emp;
        v_dv             := r.dvrun_emp;
        v_nombre         := r.pnombre_emp;
        v_apellido       := r.appaterno_emp;
        v_fecha_nac      := r.fecha_nac;
        v_fecha_contrato := r.fecha_contrato;
        v_sueldo         := r.sueldo_base;
        v_estado_civil   := r.nombre_estado_civil;

        -- ====================================================
        -- AÑOS DE SERVICIO
        -- ====================================================
        v_anios_servicio := ROUND(MONTHS_BETWEEN(SYSDATE, v_fecha_contrato) / 12);

        -- ====================================================
        -- USUARIO
        -- ====================================================
        v_usuario :=
              LOWER(SUBSTR(v_estado_civil,1,1))
           || LOWER(SUBSTR(v_nombre,1,3))
           || LENGTH(v_nombre)
           || '*'
           || SUBSTR(v_sueldo,-1)
           || v_dv
           || v_anios_servicio;

        IF v_anios_servicio < 10 THEN
            v_usuario := v_usuario || 'X';
        END IF;

        -- ====================================================
        -- CLAVE
        -- ====================================================
        v_clave :=
              SUBSTR(v_run,3,1)
           || (EXTRACT(YEAR FROM v_fecha_nac) + 2)
           || LPAD(TO_CHAR(SUBSTR(v_sueldo,-3) - 1),3,'0');

        IF v_estado_civil IN ('CASADO','ACUERDO DE UNION CIVIL') THEN
            v_clave := v_clave || LOWER(SUBSTR(v_apellido,1,2));
        ELSIF v_estado_civil IN ('SOLTERO','DIVORCIADO') THEN
            v_clave := v_clave || LOWER(SUBSTR(v_apellido,1,1) || SUBSTR(v_apellido,-1,1));
        ELSIF v_estado_civil = 'VIUDO' THEN
            v_clave := v_clave || LOWER(SUBSTR(v_apellido,-3,2));
        ELSE
            v_clave := v_clave || LOWER(SUBSTR(v_apellido,-2,2));
        END IF;

        v_clave := v_clave || v_id_emp || :v_fecha_proceso;

        -- ====================================================
        -- INSERT
        -- ====================================================
        INSERT INTO usuario_clave
        VALUES (
            v_id_emp,
            v_run,
            v_dv,
            v_nombre || ' ' || v_apellido,
            v_usuario,
            v_clave
        );

        v_contador := v_contador + 1;

    END LOOP;

    -- ========================================================
    -- COMMIT / ROLLBACK
    -- ========================================================
    IF v_contador = v_total_emp THEN
        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Proceso finalizado correctamente. Empleados procesados: ' || v_contador);
    ELSE
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error en el proceso. Transaccion revertida.');
    END IF;

END;
/



-- ========================================================
    -- PRUEBAS
-- ========================================================

SELECT COUNT(*) FROM usuario_clave;

-- ========================================================

SELECT *
FROM usuario_clave
ORDER BY id_emp;


