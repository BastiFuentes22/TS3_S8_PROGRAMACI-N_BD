/* ============================================================
   PRY2206 - Semana 8 - Actividad Sumativa
   Alumno: Bastián Fuentes
   Base de datos: Oracle XE (Local)
   ============================================================ */

SET SERVEROUTPUT ON;

PROMPT =========================================================
PROMPT ===============  CASO 1: TRIGGER + PRUEBAS  =============
PROMPT =========================================================

---------------------------------------------------------------
-- CASO 1 - TRIGGER: actualiza TOTAL_CONSUMOS ante INSERT/UPDATE/DELETE en CONSUMO
---------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_actualiza_total_consumos
AFTER INSERT OR UPDATE OR DELETE
ON CONSUMO
FOR EACH ROW
BEGIN
   IF INSERTING THEN
      UPDATE TOTAL_CONSUMOS
         SET MONTO_CONSUMOS = NVL(MONTO_CONSUMOS, 0) + NVL(:NEW.MONTO, 0)
       WHERE ID_HUESPED = :NEW.ID_HUESPED;

   ELSIF DELETING THEN
      UPDATE TOTAL_CONSUMOS
         SET MONTO_CONSUMOS = NVL(MONTO_CONSUMOS, 0) - NVL(:OLD.MONTO, 0)
       WHERE ID_HUESPED = :OLD.ID_HUESPED;

   ELSIF UPDATING THEN
      UPDATE TOTAL_CONSUMOS
         SET MONTO_CONSUMOS = NVL(MONTO_CONSUMOS, 0) +
                              (NVL(:NEW.MONTO, 0) - NVL(:OLD.MONTO, 0))
       WHERE ID_HUESPED = :NEW.ID_HUESPED;
   END IF;
END;
/
SHOW ERRORS TRIGGER trg_actualiza_total_consumos;

---------------------------------------------------------------
-- CASO 1 - PRUEBAS (INSERT / DELETE / UPDATE)
-- Importante: estas pruebas afectan datos, por eso incluyen COMMIT.
---------------------------------------------------------------
DECLARE
  v_total_antes   NUMBER;
  v_total_despues NUMBER;

  v_ult_id  NUMBER;
  v_new_id  NUMBER;

  v_id_huesped   NUMBER;
  v_monto        NUMBER;
  v_monto_old    NUMBER;
BEGIN
  -------------------------------------------------------------
  -- PRUEBA 1: INSERT (ID_HUESPED = 340006, ID_RESERVA = 1587, MONTO = 150)
  -------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE(CHR(10)||'=== PRUEBA INSERT (340006, +150) ===');

  SELECT MONTO_CONSUMOS INTO v_total_antes
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = 340006;

  SELECT MAX(ID_CONSUMO) INTO v_ult_id FROM CONSUMO;
  v_new_id := v_ult_id + 1;

  INSERT INTO CONSUMO (ID_CONSUMO, ID_RESERVA, ID_HUESPED, MONTO)
  VALUES (v_new_id, 1587, 340006, 150);

  COMMIT;

  SELECT MONTO_CONSUMOS INTO v_total_despues
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = 340006;

  DBMS_OUTPUT.PUT_LINE('ID nuevo consumo: '||v_new_id);
  DBMS_OUTPUT.PUT_LINE('Total antes: '||v_total_antes||' | Total después: '||v_total_despues);

  -------------------------------------------------------------
  -- PRUEBA 2: DELETE (ID_CONSUMO = 11473)
  -------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE(CHR(10)||'=== PRUEBA DELETE (ID_CONSUMO 11473) ===');

  SELECT ID_HUESPED, MONTO
  INTO v_id_huesped, v_monto
  FROM CONSUMO
  WHERE ID_CONSUMO = 11473;

  SELECT MONTO_CONSUMOS INTO v_total_antes
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = v_id_huesped;

  DELETE FROM CONSUMO
  WHERE ID_CONSUMO = 11473;

  COMMIT;

  SELECT MONTO_CONSUMOS INTO v_total_despues
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = v_id_huesped;

  DBMS_OUTPUT.PUT_LINE('Huésped: '||v_id_huesped||' | Monto eliminado: '||v_monto);
  DBMS_OUTPUT.PUT_LINE('Total antes: '||v_total_antes||' | Total después: '||v_total_despues);

  -------------------------------------------------------------
  -- PRUEBA 3: UPDATE (ID_CONSUMO = 10688, MONTO -> 95)
  -------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE(CHR(10)||'=== PRUEBA UPDATE (ID_CONSUMO 10688 -> 95) ===');

  SELECT ID_HUESPED, MONTO
  INTO v_id_huesped, v_monto_old
  FROM CONSUMO
  WHERE ID_CONSUMO = 10688;

  SELECT MONTO_CONSUMOS INTO v_total_antes
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = v_id_huesped;

  UPDATE CONSUMO
  SET MONTO = 95
  WHERE ID_CONSUMO = 10688;

  COMMIT;

  SELECT MONTO_CONSUMOS INTO v_total_despues
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = v_id_huesped;

  DBMS_OUTPUT.PUT_LINE('Huésped: '||v_id_huesped||' | Monto antes: '||v_monto_old||' | Monto nuevo: 95');
  DBMS_OUTPUT.PUT_LINE('Total antes: '||v_total_antes||' | Total después: '||v_total_despues);
  DBMS_OUTPUT.PUT_LINE('Diferencia esperada en total: '||(95 - v_monto_old));
END;
/
-- (Opcional) Consulta rápida para revisar un total específico
-- SELECT * FROM TOTAL_CONSUMOS WHERE ID_HUESPED IN (340006,340004,340008);

PROMPT =========================================================
PROMPT ==============  CASO 2: PACKAGE + PROCESO  ==============
PROMPT =========================================================

---------------------------------------------------------------
-- CASO 2 - Procedimiento para registrar errores
-- Requiere la secuencia SQ_ERROR para REG_ERRORES.ID_ERROR
---------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registra_error(
  p_nomsubprograma IN VARCHAR2,
  p_msg_error      IN VARCHAR2
) IS
BEGIN
  INSERT INTO REG_ERRORES (ID_ERROR, NOMSUBPROGRAMA, MSG_ERROR)
  VALUES (SQ_ERROR.NEXTVAL, p_nomsubprograma, SUBSTR(p_msg_error,1,300));
EXCEPTION
  WHEN OTHERS THEN
    NULL;
END;
/
SHOW ERRORS;

---------------------------------------------------------------
-- CASO 2 - Función: nombre de agencia del huésped
---------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_nombre_agencia(p_id_huesped IN NUMBER)
RETURN VARCHAR2
IS
  v_id_agencia  HUESPED.ID_AGENCIA%TYPE;
  v_nom_agencia AGENCIA.NOM_AGENCIA%TYPE;
BEGIN
  SELECT ID_AGENCIA
  INTO v_id_agencia
  FROM HUESPED
  WHERE ID_HUESPED = p_id_huesped;

  SELECT NOM_AGENCIA
  INTO v_nom_agencia
  FROM AGENCIA
  WHERE ID_AGENCIA = v_id_agencia;

  RETURN NVL(v_nom_agencia, 'NO REGISTRA AGENCIA');

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 'NO REGISTRA AGENCIA';
  WHEN OTHERS THEN
    sp_registra_error('FN_NOMBRE_AGENCIA', SQLERRM);
    RETURN 'NO REGISTRA AGENCIA';
END;
/
SHOW ERRORS;

---------------------------------------------------------------
-- CASO 2 - Package: total tours por huésped
-- Usa: HUESPED_TOUR (NUM_PERSONAS) + TOUR (VALOR_TOUR)
---------------------------------------------------------------
CREATE OR REPLACE PACKAGE pkg_tours AS
  FUNCTION fn_total_tours_huesped(p_id_huesped IN NUMBER) RETURN NUMBER;
END pkg_tours;
/
SHOW ERRORS;

CREATE OR REPLACE PACKAGE BODY pkg_tours AS
  FUNCTION fn_total_tours_huesped(p_id_huesped IN NUMBER) RETURN NUMBER IS
    v_total NUMBER := 0;
  BEGIN
    SELECT NVL(SUM(t.VALOR_TOUR * NVL(ht.NUM_PERSONAS,1)), 0)
    INTO v_total
    FROM HUESPED_TOUR ht
    JOIN TOUR t ON t.ID_TOUR = ht.ID_TOUR
    WHERE ht.ID_HUESPED = p_id_huesped;

    RETURN v_total;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN 0;
    WHEN OTHERS THEN
      sp_registra_error('PKG_TOURS.FN_TOTAL_TOURS_HUESPED', SQLERRM);
      RETURN 0;
  END;
END pkg_tours;
/
SHOW ERRORS;

---------------------------------------------------------------
-- CASO 2 - Función: total consumos desde TOTAL_CONSUMOS
---------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_total_consumos(p_id_huesped IN NUMBER)
RETURN NUMBER
IS
  v_total NUMBER := 0;
BEGIN
  SELECT NVL(MONTO_CONSUMOS,0)
  INTO v_total
  FROM TOTAL_CONSUMOS
  WHERE ID_HUESPED = p_id_huesped;

  RETURN v_total;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 0;
  WHEN OTHERS THEN
    sp_registra_error('FN_TOTAL_CONSUMOS', SQLERRM);
    RETURN 0;
END;
/
SHOW ERRORS;

---------------------------------------------------------------
-- CASO 2 - Procedimiento principal: carga DETALLE_DIARIO_HUESPEDES
-- Regla descuento agencia: SOLO "VIAJES ALBERTI" => 12%
---------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_proceso_diario(
  p_fecha_proceso IN DATE,
  p_tipo_cambio   IN NUMBER
) IS
  v_nombre        VARCHAR2(60);
  v_agencia       VARCHAR2(40);

  v_alojamiento   NUMBER := 0;
  v_consumos      NUMBER := 0;
  v_tours         NUMBER := 0;

  v_subtotal      NUMBER := 0;
  v_desc_consumos NUMBER := 0;
  v_desc_agencia  NUMBER := 0;
  v_total         NUMBER := 0;
BEGIN
  -- Limpieza
  DELETE FROM DETALLE_DIARIO_HUESPEDES;
  DELETE FROM REG_ERRORES;
  COMMIT;

  -- Reservas que salen en la fecha indicada (INGRESO + ESTADIA)
  FOR r IN (
    SELECT r.ID_RESERVA, r.ID_HUESPED, r.INGRESO, r.ESTADIA,
           h.APPAT_HUESPED, h.APMAT_HUESPED, h.NOM_HUESPED
    FROM RESERVA r
    JOIN HUESPED h ON h.ID_HUESPED = r.ID_HUESPED
    WHERE (r.INGRESO + r.ESTADIA) = TRUNC(p_fecha_proceso)
  ) LOOP

    v_nombre  := r.NOM_HUESPED || ' ' || r.APPAT_HUESPED || ' ' || r.APMAT_HUESPED;
    v_agencia := fn_nombre_agencia(r.ID_HUESPED);

    v_consumos := fn_total_consumos(r.ID_HUESPED);
    v_tours    := pkg_tours.fn_total_tours_huesped(r.ID_HUESPED);

    -- ALOJAMIENTO (base usada para pruebas; ajustable según pauta)
    v_alojamiento := ROUND((35000 / p_tipo_cambio) * r.ESTADIA);

    v_subtotal := ROUND(v_alojamiento + v_consumos + v_tours);

    -- Descuento consumos (si la pauta define uno, aquí se calcula)
    v_desc_consumos := 0;

    -- Descuento agencia: SOLO "Viajes Alberti" => 12%
    IF UPPER(TRIM(v_agencia)) = UPPER('VIAJES ALBERTI') THEN
      v_desc_agencia := ROUND(v_subtotal * 0.12);
    ELSE
      v_desc_agencia := 0;
    END IF;

    v_total := v_subtotal - v_desc_consumos - v_desc_agencia;

    INSERT INTO DETALLE_DIARIO_HUESPEDES
      (ID_HUESPED, NOMBRE, AGENCIA, ALOJAMIENTO, CONSUMOS, TOURS,
       SUBTOTAL_PAGO, DESCUENTO_CONSUMOS, DESCUENTOS_AGENCIA, TOTAL)
    VALUES
      (r.ID_HUESPED, v_nombre, v_agencia, v_alojamiento, v_consumos, v_tours,
       v_subtotal, v_desc_consumos, v_desc_agencia, v_total);

  END LOOP;

  COMMIT;

EXCEPTION
  WHEN OTHERS THEN
    sp_registra_error('SP_PROCESO_DIARIO', SQLERRM);
END;
/
SHOW ERRORS;

---------------------------------------------------------------
-- CASO 2 - EJECUCIÓN DE PRUEBA + VERIFICACIONES
-- (Fecha válida según tus datos: 2021-10-03 tiene 3 salidas)
---------------------------------------------------------------
PROMPT === EJECUCION CASO 2: sp_proceso_diario(2021-10-03, 915) ===
EXEC sp_proceso_diario(DATE '2021-10-03', 915);

PROMPT === VERIFICACION: cantidad de filas generadas ===
SELECT COUNT(*) AS FILAS_DETALLE
FROM DETALLE_DIARIO_HUESPEDES;

PROMPT === VERIFICACION: detalle generado ===
SELECT ID_HUESPED, NOMBRE, AGENCIA,
       ALOJAMIENTO, CONSUMOS, TOURS,
       SUBTOTAL_PAGO, DESCUENTO_CONSUMOS, DESCUENTOS_AGENCIA, TOTAL
FROM DETALLE_DIARIO_HUESPEDES
ORDER BY ID_HUESPED;

PROMPT === VERIFICACION: errores (deberia ser 0) ===
SELECT COUNT(*) AS FILAS_ERRORES
FROM REG_ERRORES;

-- Si quieres ver el detalle del error (si existiera):
-- SELECT * FROM REG_ERRORES ORDER BY ID_ERROR;