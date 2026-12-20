-- DDL referensi, diekstrak dari TOC backup.dump PostgreSQL 18.1.
-- Restore utama: pg_restore --no-owner --no-acl -d geoportal_malang database/backup.dump
-- Jangan jalankan DDL ini sebelum restore; ini bukan pengganti pemulihan data.
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SET check_function_bodies = false;
SELECT pg_catalog.set_config('search_path', '', false);

-- SCHEMA : .ogr_system_tables
CREATE SCHEMA ogr_system_tables;

-- SCHEMA : .stg
CREATE SCHEMA stg;

-- EXTENSION : .postgis
CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;

-- COMMENT : .EXTENSION postgis
COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';

-- FUNCTION : ogr_system_tables.event_trigger_function_for_metadata()
CREATE FUNCTION ogr_system_tables.event_trigger_function_for_metadata() RETURNS event_trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    obj record;
BEGIN
  IF has_schema_privilege('ogr_system_tables', 'USAGE') THEN
   IF has_table_privilege('ogr_system_tables.metadata', 'DELETE') THEN
    FOR obj IN SELECT * FROM pg_event_trigger_dropped_objects()
    LOOP
        IF obj.object_type = 'table' THEN
            DELETE FROM ogr_system_tables.metadata m WHERE m.schema_name = obj.schema_name AND m.table_name = obj.object_name;
        END IF;
    END LOOP;
   END IF;
  END IF;
END;
$$;

-- FUNCTION : public.fn_info_titik(double precision, double precision)
CREATE FUNCTION public.fn_info_titik(p_lon double precision, p_lat double precision) RETURNS TABLE(nama_kec text, tutupan text, kelas_banjir text, kelas_banjir_bandang text, kelas_longsor text)
    LANGUAGE sql STABLE
    AS $$
  WITH p AS (SELECT ST_Transform(ST_SetSRID(ST_MakePoint(p_lon, p_lat), 4326), 32749) AS g)
  SELECT (SELECT k.nama_kec FROM kecamatan k WHERE ST_Intersects(k.geom, p.g) LIMIT 1),
         coalesce((SELECT t.kelas::text FROM tutupan_lahan t WHERE ST_Intersects(t.geom, p.g) LIMIT 1), 'Bukan permukiman/lahan produktif'),
         coalesce((SELECT z.kelas::text FROM zona_bahaya z WHERE z.jenis_bahaya = 'Banjir'         AND ST_Intersects(z.geom, p.g) ORDER BY z.skor DESC LIMIT 1), 'Di luar zona'),
         coalesce((SELECT z.kelas::text FROM zona_bahaya z WHERE z.jenis_bahaya = 'Banjir Bandang' AND ST_Intersects(z.geom, p.g) ORDER BY z.skor DESC LIMIT 1), 'Di luar zona'),
         coalesce((SELECT z.kelas::text FROM zona_bahaya z WHERE z.jenis_bahaya = 'Tanah Longsor'  AND ST_Intersects(z.geom, p.g) ORDER BY z.skor DESC LIMIT 1), 'Di luar zona')
  FROM p;
$$;

-- FUNCTION : public.fn_lahan_dalam_radius(double precision, double precision, double precision)
CREATE FUNCTION public.fn_lahan_dalam_radius(p_lon double precision, p_lat double precision, p_radius_m double precision DEFAULT 1000) RETURNS TABLE(kategori text, kelas text, jarak_m numeric, luas_ha numeric, skor_banjir integer, skor_banjir_bandang integer, skor_longsor integer, geom public.geometry)
    LANGUAGE sql STABLE
    AS $$
  WITH p AS (SELECT ST_Transform(ST_SetSRID(ST_MakePoint(p_lon, p_lat), 4326), 32749) AS g)
  SELECT t.kategori, t.kelas::text,
         round(ST_Distance(t.geom, p.g)::numeric, 0),
         t.luas_ha,
         coalesce((SELECT max(z.skor) FROM zona_bahaya z WHERE z.jenis_bahaya = 'Banjir'         AND ST_Intersects(z.geom, t.geom)), 0),
         coalesce((SELECT max(z.skor) FROM zona_bahaya z WHERE z.jenis_bahaya = 'Banjir Bandang' AND ST_Intersects(z.geom, t.geom)), 0),
         coalesce((SELECT max(z.skor) FROM zona_bahaya z WHERE z.jenis_bahaya = 'Tanah Longsor'  AND ST_Intersects(z.geom, t.geom)), 0),
         t.geom
  FROM tutupan_lahan t, p
  WHERE ST_DWithin(t.geom, p.g, p_radius_m)
  ORDER BY 3;
$$;

-- FUNCTION : public.fn_lahan_terpapar(text, integer, text, text)
CREATE FUNCTION public.fn_lahan_terpapar(p_jenis text, p_skor_min integer DEFAULT 2, p_kategori text DEFAULT NULL::text, p_kode_kec text DEFAULT NULL::text) RETURNS TABLE(kategori text, kelas text, kelas_bahaya text, luas_ha numeric, geom public.geometry)
    LANGUAGE sql STABLE
    AS $$
  SELECT t.kategori, t.kelas::text, max(z.kelas)::text,
         round((ST_Area(ST_Union(ST_Intersection(t.geom, z.geom))) / 10000)::numeric, 2),
         ST_Multi(ST_CollectionExtract(ST_Union(ST_Intersection(t.geom, z.geom)), 3))
  FROM tutupan_lahan t
  JOIN zona_bahaya z ON z.jenis_bahaya = p_jenis AND z.skor >= p_skor_min
                    AND ST_Intersects(t.geom, z.geom)
  WHERE (p_kategori IS NULL OR t.kategori = p_kategori)
    AND (p_kode_kec IS NULL
         OR EXISTS (SELECT 1 FROM kecamatan k WHERE k.kode_kec = p_kode_kec AND ST_Intersects(k.geom, t.geom)))
  GROUP BY t.fid, t.kategori, t.kelas;
$$;

-- TABLE : ogr_system_tables.metadata
CREATE TABLE ogr_system_tables.metadata (
    id integer NOT NULL,
    schema_name text NOT NULL,
    table_name text NOT NULL,
    metadata text
);

-- SEQUENCE : ogr_system_tables.metadata_id_seq
CREATE SEQUENCE ogr_system_tables.metadata_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY : ogr_system_tables.metadata_id_seq
ALTER SEQUENCE ogr_system_tables.metadata_id_seq OWNED BY ogr_system_tables.metadata.id;

-- TABLE : public.dataset_metadata
CREATE TABLE public.dataset_metadata (
    dataset_id character varying(10) NOT NULL,
    judul text NOT NULL,
    abstrak text,
    kata_kunci text,
    nama_tabel text,
    jumlah_fitur integer,
    tipe_geometri character varying(20),
    skala_resolusi text,
    kualitas_catatan text,
    produsen text NOT NULL,
    kontak text,
    tahun_data smallint,
    tanggal_rilis date,
    periode_pembaruan text,
    crs_epsg integer,
    format_distribusi text,
    lisensi text NOT NULL,
    atribusi text,
    batasan_penggunaan text,
    layanan_wms text,
    layanan_wfs text
);

-- TABLE : public.kecamatan
CREATE TABLE public.kecamatan (
    id integer NOT NULL,
    kode_kec character varying(10) NOT NULL,
    nama_kec text NOT NULL,
    ibukota_kec text,
    luas_km2 numeric(10,2),
    jumlah_penduduk integer,
    kepadatan_jiwa_km2 numeric(10,1),
    dataset_id character varying(10) DEFAULT 'DS02'::character varying NOT NULL,
    geom public.geometry(MultiPolygon,32749) NOT NULL,
    CONSTRAINT kecamatan_jumlah_penduduk_check CHECK ((jumlah_penduduk >= 0)),
    CONSTRAINT kecamatan_luas_km2_check CHECK ((luas_km2 > (0)::numeric))
);

-- SEQUENCE : public.kecamatan_id_seq
ALTER TABLE public.kecamatan ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.kecamatan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE : public.lahan_produktif
CREATE TABLE public.lahan_produktif (
    id integer NOT NULL,
    kode_kelas smallint NOT NULL,
    kelas character varying(30) NOT NULL,
    luas_ha numeric(12,2),
    dataset_id character varying(10) DEFAULT 'DS09'::character varying NOT NULL,
    geom public.geometry(Polygon,32749) NOT NULL,
    CONSTRAINT lahan_produktif_kelas_check CHECK (((kelas)::text = ANY ((ARRAY['Sawah'::character varying, 'Ladang'::character varying, 'Perkebunan'::character varying, 'Tanaman Campuran'::character varying])::text[])))
);

-- COMMENT : public.TABLE lahan_produktif
COMMENT ON TABLE public.lahan_produktif IS 'Sawah, ladang, perkebunan, tanaman campuran RBI 1:25.000 BIG (2022); tutupan lahan, bukan status legalitas';

-- SEQUENCE : public.lahan_produktif_id_seq
ALTER TABLE public.lahan_produktif ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.lahan_produktif_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE : public.permukiman
CREATE TABLE public.permukiman (
    id integer NOT NULL,
    kode_kelas smallint NOT NULL,
    kelas character varying(30) NOT NULL,
    luas_ha numeric(12,2),
    dataset_id character varying(10) DEFAULT 'DS08'::character varying NOT NULL,
    geom public.geometry(Polygon,32749) NOT NULL,
    CONSTRAINT permukiman_kelas_check CHECK (((kelas)::text = ANY ((ARRAY['Permukiman'::character varying, 'Perumahan'::character varying])::text[])))
);

-- COMMENT : public.TABLE permukiman
COMMENT ON TABLE public.permukiman IS 'Permukiman dan perumahan RBI 1:25.000 BIG (2022); tutupan lahan, bukan status legalitas';

-- VIEW : public.tutupan_lahan
CREATE VIEW public.tutupan_lahan AS
 SELECT ('P'::text || permukiman.id) AS fid,
    permukiman.kode_kelas,
    permukiman.kelas,
    'Permukiman'::text AS kategori,
    permukiman.luas_ha,
    permukiman.dataset_id,
    permukiman.geom
   FROM public.permukiman
UNION ALL
 SELECT ('L'::text || lahan_produktif.id) AS fid,
    lahan_produktif.kode_kelas,
    lahan_produktif.kelas,
    'Lahan Produktif'::text AS kategori,
    lahan_produktif.luas_ha,
    lahan_produktif.dataset_id,
    lahan_produktif.geom
   FROM public.lahan_produktif;

-- MATERIALIZED VIEW : public.mv_tutupan_kecamatan
CREATE MATERIALIZED VIEW public.mv_tutupan_kecamatan AS
 SELECT k.kode_kec,
    t.kategori,
    public.st_multi(public.st_collectionextract(public.st_union(public.st_intersection(k.geom, t.geom)), 3)) AS geom
   FROM (public.kecamatan k
     JOIN public.tutupan_lahan t ON (public.st_intersects(k.geom, t.geom)))
  GROUP BY k.kode_kec, t.kategori
  WITH NO DATA;

-- TABLE : public.zona_bahaya
CREATE TABLE public.zona_bahaya (
    id integer NOT NULL,
    jenis_bahaya character varying(20) NOT NULL,
    kelas character varying(10) NOT NULL,
    skor smallint NOT NULL,
    luas_ha numeric(12,2),
    sumber text,
    dataset_id character varying(10) DEFAULT 'DS07'::character varying NOT NULL,
    geom public.geometry(Polygon,32749) NOT NULL,
    CONSTRAINT zona_bahaya_jenis_bahaya_check CHECK (((jenis_bahaya)::text = ANY ((ARRAY['Banjir'::character varying, 'Banjir Bandang'::character varying, 'Tanah Longsor'::character varying])::text[]))),
    CONSTRAINT zona_bahaya_kelas_check CHECK (((kelas)::text = ANY ((ARRAY['Rendah'::character varying, 'Sedang'::character varying, 'Tinggi'::character varying])::text[]))),
    CONSTRAINT zona_bahaya_skor_check CHECK (((skor >= 1) AND (skor <= 3)))
);

-- COMMENT : public.TABLE zona_bahaya
COMMENT ON TABLE public.zona_bahaya IS 'Indeks bahaya InaRISK BNPB (resolusi 100 m), kelas Rendah/Sedang/Tinggi pada batas 0,333 dan 0,667';

-- MATERIALIZED VIEW : public.mv_lahan_terpapar_kecamatan
CREATE MATERIALIZED VIEW public.mv_lahan_terpapar_kecamatan AS
 WITH bk AS (
         SELECT k.kode_kec,
            z.jenis_bahaya,
            public.st_union(public.st_intersection(k.geom, z.geom)) AS g
           FROM (public.kecamatan k
             JOIN public.zona_bahaya z ON (((z.skor >= 2) AND public.st_intersects(k.geom, z.geom))))
          GROUP BY k.kode_kec, z.jenis_bahaya
        ), kombinasi AS (
         SELECT k.kode_kec,
            k.nama_kec,
            c.kategori,
            j.jenis_bahaya
           FROM ((public.kecamatan k
             CROSS JOIN ( VALUES ('Permukiman'::text), ('Lahan Produktif'::text)) c(kategori))
             CROSS JOIN ( VALUES ('Banjir'::text), ('Banjir Bandang'::text), ('Tanah Longsor'::text)) j(jenis_bahaya))
        )
 SELECT x.kode_kec,
    x.nama_kec,
    x.kategori,
    x.jenis_bahaya,
    round(((COALESCE(public.st_area(l.geom), (0)::double precision) / (10000)::double precision))::numeric, 1) AS luas_lahan_ha,
    round(((COALESCE(public.st_area(public.st_intersection(l.geom, b.g)), (0)::double precision) / (10000)::double precision))::numeric, 1) AS luas_terpapar_ha
   FROM ((kombinasi x
     LEFT JOIN public.mv_tutupan_kecamatan l ON ((((l.kode_kec)::text = (x.kode_kec)::text) AND (l.kategori = x.kategori))))
     LEFT JOIN bk b ON ((((b.kode_kec)::text = (x.kode_kec)::text) AND ((b.jenis_bahaya)::text = x.jenis_bahaya))))
  WITH NO DATA;

-- TABLE : public.penduduk_kecamatan
CREATE TABLE public.penduduk_kecamatan (
    kode_kec character varying(10) NOT NULL,
    tahun smallint NOT NULL,
    jumlah_penduduk integer NOT NULL,
    laki_laki integer,
    perempuan integer,
    jumlah_kk integer,
    usia_sekolah_7_18 integer,
    laju_pertumbuhan_pct numeric(5,2),
    sumber text,
    dataset_id character varying(10) DEFAULT 'DS10'::character varying NOT NULL,
    CONSTRAINT penduduk_kecamatan_check CHECK (((laki_laki + perempuan) = jumlah_penduduk)),
    CONSTRAINT penduduk_kecamatan_jumlah_penduduk_check CHECK ((jumlah_penduduk >= 0))
);

-- SEQUENCE : public.permukiman_id_seq
ALTER TABLE public.permukiman ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.permukiman_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- VIEW : public.v_ringkasan_kecamatan
CREATE VIEW public.v_ringkasan_kecamatan AS
 WITH lt AS (
         SELECT mv_lahan_terpapar_kecamatan.kode_kec,
            max(mv_lahan_terpapar_kecamatan.luas_lahan_ha) FILTER (WHERE (mv_lahan_terpapar_kecamatan.kategori = 'Permukiman'::text)) AS permukiman_ha,
            max(mv_lahan_terpapar_kecamatan.luas_lahan_ha) FILTER (WHERE (mv_lahan_terpapar_kecamatan.kategori = 'Lahan Produktif'::text)) AS lahan_produktif_ha,
            sum(mv_lahan_terpapar_kecamatan.luas_terpapar_ha) FILTER (WHERE ((mv_lahan_terpapar_kecamatan.kategori = 'Permukiman'::text) AND (mv_lahan_terpapar_kecamatan.jenis_bahaya = 'Banjir'::text))) AS permukiman_banjir_ha,
            sum(mv_lahan_terpapar_kecamatan.luas_terpapar_ha) FILTER (WHERE ((mv_lahan_terpapar_kecamatan.kategori = 'Permukiman'::text) AND (mv_lahan_terpapar_kecamatan.jenis_bahaya = 'Banjir Bandang'::text))) AS permukiman_banjir_bandang_ha,
            sum(mv_lahan_terpapar_kecamatan.luas_terpapar_ha) FILTER (WHERE ((mv_lahan_terpapar_kecamatan.kategori = 'Permukiman'::text) AND (mv_lahan_terpapar_kecamatan.jenis_bahaya = 'Tanah Longsor'::text))) AS permukiman_longsor_ha,
            sum(mv_lahan_terpapar_kecamatan.luas_terpapar_ha) FILTER (WHERE ((mv_lahan_terpapar_kecamatan.kategori = 'Lahan Produktif'::text) AND (mv_lahan_terpapar_kecamatan.jenis_bahaya = 'Banjir'::text))) AS lahan_produktif_banjir_ha,
            sum(mv_lahan_terpapar_kecamatan.luas_terpapar_ha) FILTER (WHERE ((mv_lahan_terpapar_kecamatan.kategori = 'Lahan Produktif'::text) AND (mv_lahan_terpapar_kecamatan.jenis_bahaya = 'Banjir Bandang'::text))) AS lahan_produktif_banjir_bandang_ha,
            sum(mv_lahan_terpapar_kecamatan.luas_terpapar_ha) FILTER (WHERE ((mv_lahan_terpapar_kecamatan.kategori = 'Lahan Produktif'::text) AND (mv_lahan_terpapar_kecamatan.jenis_bahaya = 'Tanah Longsor'::text))) AS lahan_produktif_longsor_ha
           FROM public.mv_lahan_terpapar_kecamatan
          GROUP BY mv_lahan_terpapar_kecamatan.kode_kec
        )
 SELECT k.id,
    k.kode_kec,
    k.nama_kec,
    k.luas_km2,
    p.jumlah_penduduk,
    round(((p.jumlah_penduduk)::numeric / k.luas_km2), 1) AS kepadatan_jiwa_km2,
    p.laju_pertumbuhan_pct,
    lt.permukiman_ha,
    lt.lahan_produktif_ha,
    lt.permukiman_banjir_ha,
    lt.permukiman_banjir_bandang_ha,
    lt.permukiman_longsor_ha,
    round((((100)::numeric * lt.permukiman_longsor_ha) / NULLIF(lt.permukiman_ha, (0)::numeric)), 1) AS persen_permukiman_longsor,
    lt.lahan_produktif_banjir_ha,
    lt.lahan_produktif_banjir_bandang_ha,
    lt.lahan_produktif_longsor_ha,
    round((((100)::numeric * lt.lahan_produktif_banjir_ha) / NULLIF(lt.lahan_produktif_ha, (0)::numeric)), 1) AS persen_lahan_produktif_banjir,
    k.geom
   FROM ((public.kecamatan k
     LEFT JOIN public.penduduk_kecamatan p ON ((((p.kode_kec)::text = (k.kode_kec)::text) AND (p.tahun = 2026))))
     LEFT JOIN lt ON (((lt.kode_kec)::text = (k.kode_kec)::text)));

-- VIEW : public.v_tutupan_per_kecamatan
CREATE VIEW public.v_tutupan_per_kecamatan AS
 SELECT k.kode_kec,
    k.nama_kec,
    t.kategori,
    t.kelas,
    round(((sum(public.st_area(public.st_intersection(k.geom, t.geom))) / (10000)::double precision))::numeric, 1) AS luas_ha
   FROM (public.kecamatan k
     JOIN public.tutupan_lahan t ON (public.st_intersects(k.geom, t.geom)))
  GROUP BY k.kode_kec, k.nama_kec, t.kategori, t.kelas;

-- SEQUENCE : public.zona_bahaya_id_seq
ALTER TABLE public.zona_bahaya ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.zona_bahaya_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE : stg.bahaya_banjir
CREATE TABLE stg.bahaya_banjir (
    fid integer NOT NULL,
    geom public.geometry(MultiPolygon,32749),
    class integer,
    source character varying
);

-- COMMENT : stg.TABLE bahaya_banjir
COMMENT ON TABLE stg.bahaya_banjir IS '{
  "service": "layer_bahaya_banjir",
  "url": "https://gis.bnpb.go.id/server/rest/services/inarisk/layer_bahaya_banjir/ImageServer",
  "kind": "ImageServer",
  "region": "Indonesia",
  "pixel_size_m": [
    100.0,
    100.0
  ],
  "crs": "EPSG:3395",
  "accessed_utc": "2026-12-04T12:47:22.084846+00:00",
  "data_year": null,
  "numeric": true
}';

-- TABLE : stg.bahaya_banjir_bandang
CREATE TABLE stg.bahaya_banjir_bandang (
    fid integer NOT NULL,
    geom public.geometry(MultiPolygon,32749),
    class integer,
    source character varying
);

-- COMMENT : stg.TABLE bahaya_banjir_bandang
COMMENT ON TABLE stg.bahaya_banjir_bandang IS '{
  "service": "layer_bahaya_banjir_bandang",
  "url": "https://gis.bnpb.go.id/server/rest/services/inarisk/layer_bahaya_banjir_bandang/ImageServer",
  "kind": "ImageServer",
  "region": "Indonesia",
  "pixel_size_m": [
    100.0,
    100.0
  ],
  "crs": "EPSG:3395",
  "accessed_utc": "2026-12-04T12:47:49.055642+00:00",
  "data_year": null,
  "numeric": true
}';

-- SEQUENCE : stg.bahaya_banjir_bandang_fid_seq
CREATE SEQUENCE stg.bahaya_banjir_bandang_fid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY : stg.bahaya_banjir_bandang_fid_seq
ALTER SEQUENCE stg.bahaya_banjir_bandang_fid_seq OWNED BY stg.bahaya_banjir_bandang.fid;

-- SEQUENCE : stg.bahaya_banjir_fid_seq
CREATE SEQUENCE stg.bahaya_banjir_fid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY : stg.bahaya_banjir_fid_seq
ALTER SEQUENCE stg.bahaya_banjir_fid_seq OWNED BY stg.bahaya_banjir.fid;

-- TABLE : stg.bahaya_longsor
CREATE TABLE stg.bahaya_longsor (
    fid integer NOT NULL,
    class integer,
    source character varying,
    geom public.geometry(MultiPolygon,32749)
);

-- SEQUENCE : stg.bahaya_longsor_fid_seq
CREATE SEQUENCE stg.bahaya_longsor_fid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY : stg.bahaya_longsor_fid_seq
ALTER SEQUENCE stg.bahaya_longsor_fid_seq OWNED BY stg.bahaya_longsor.fid;

-- TABLE : stg.batas_kec
CREATE TABLE stg.batas_kec (
    fid integer NOT NULL,
    geom public.geometry(MultiPolygon,32749),
    namobj character varying(250),
    kdcpum character varying(50),
    wadmkc character varying(50)
);

-- SEQUENCE : stg.batas_kec_fid_seq
CREATE SEQUENCE stg.batas_kec_fid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY : stg.batas_kec_fid_seq
ALTER SEQUENCE stg.batas_kec_fid_seq OWNED BY stg.batas_kec.fid;

-- TABLE : stg.penduduk_baris
CREATE TABLE stg.penduduk_baris (
    baris text
);

-- TABLE : stg.tutupan
CREATE TABLE stg.tutupan (
    fid integer NOT NULL,
    kategori character varying(30),
    jenis character varying(30),
    geom public.geometry(MultiPolygon,32749)
);

-- SEQUENCE : stg.tutupan_fid_seq
CREATE SEQUENCE stg.tutupan_fid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- SEQUENCE OWNED BY : stg.tutupan_fid_seq
ALTER SEQUENCE stg.tutupan_fid_seq OWNED BY stg.tutupan.fid;

-- DEFAULT : ogr_system_tables.metadata id
ALTER TABLE ONLY ogr_system_tables.metadata ALTER COLUMN id SET DEFAULT nextval('ogr_system_tables.metadata_id_seq'::regclass);

-- DEFAULT : stg.bahaya_banjir fid
ALTER TABLE ONLY stg.bahaya_banjir ALTER COLUMN fid SET DEFAULT nextval('stg.bahaya_banjir_fid_seq'::regclass);

-- DEFAULT : stg.bahaya_banjir_bandang fid
ALTER TABLE ONLY stg.bahaya_banjir_bandang ALTER COLUMN fid SET DEFAULT nextval('stg.bahaya_banjir_bandang_fid_seq'::regclass);

-- DEFAULT : stg.bahaya_longsor fid
ALTER TABLE ONLY stg.bahaya_longsor ALTER COLUMN fid SET DEFAULT nextval('stg.bahaya_longsor_fid_seq'::regclass);

-- DEFAULT : stg.batas_kec fid
ALTER TABLE ONLY stg.batas_kec ALTER COLUMN fid SET DEFAULT nextval('stg.batas_kec_fid_seq'::regclass);

-- DEFAULT : stg.tutupan fid
ALTER TABLE ONLY stg.tutupan ALTER COLUMN fid SET DEFAULT nextval('stg.tutupan_fid_seq'::regclass);

-- CONSTRAINT : ogr_system_tables.metadata metadata_schema_name_table_name_key
ALTER TABLE ONLY ogr_system_tables.metadata
    ADD CONSTRAINT metadata_schema_name_table_name_key UNIQUE (schema_name, table_name);

-- CONSTRAINT : public.dataset_metadata dataset_metadata_pkey
ALTER TABLE ONLY public.dataset_metadata
    ADD CONSTRAINT dataset_metadata_pkey PRIMARY KEY (dataset_id);

-- CONSTRAINT : public.kecamatan kecamatan_kode_kec_key
ALTER TABLE ONLY public.kecamatan
    ADD CONSTRAINT kecamatan_kode_kec_key UNIQUE (kode_kec);

-- CONSTRAINT : public.kecamatan kecamatan_pkey
ALTER TABLE ONLY public.kecamatan
    ADD CONSTRAINT kecamatan_pkey PRIMARY KEY (id);

-- CONSTRAINT : public.lahan_produktif lahan_produktif_pkey
ALTER TABLE ONLY public.lahan_produktif
    ADD CONSTRAINT lahan_produktif_pkey PRIMARY KEY (id);

-- CONSTRAINT : public.penduduk_kecamatan penduduk_kecamatan_pkey
ALTER TABLE ONLY public.penduduk_kecamatan
    ADD CONSTRAINT penduduk_kecamatan_pkey PRIMARY KEY (kode_kec, tahun);

-- CONSTRAINT : public.permukiman permukiman_pkey
ALTER TABLE ONLY public.permukiman
    ADD CONSTRAINT permukiman_pkey PRIMARY KEY (id);

-- CONSTRAINT : public.zona_bahaya zona_bahaya_pkey
ALTER TABLE ONLY public.zona_bahaya
    ADD CONSTRAINT zona_bahaya_pkey PRIMARY KEY (id);

-- CONSTRAINT : stg.bahaya_banjir_bandang bahaya_banjir_bandang_pkey
ALTER TABLE ONLY stg.bahaya_banjir_bandang
    ADD CONSTRAINT bahaya_banjir_bandang_pkey PRIMARY KEY (fid);

-- CONSTRAINT : stg.bahaya_banjir bahaya_banjir_pkey
ALTER TABLE ONLY stg.bahaya_banjir
    ADD CONSTRAINT bahaya_banjir_pkey PRIMARY KEY (fid);

-- CONSTRAINT : stg.bahaya_longsor bahaya_longsor_pkey
ALTER TABLE ONLY stg.bahaya_longsor
    ADD CONSTRAINT bahaya_longsor_pkey PRIMARY KEY (fid);

-- CONSTRAINT : stg.batas_kec batas_kec_pkey
ALTER TABLE ONLY stg.batas_kec
    ADD CONSTRAINT batas_kec_pkey PRIMARY KEY (fid);

-- CONSTRAINT : stg.tutupan tutupan_pkey
ALTER TABLE ONLY stg.tutupan
    ADD CONSTRAINT tutupan_pkey PRIMARY KEY (fid);

-- INDEX : public.kecamatan_geom_gix
CREATE INDEX kecamatan_geom_gix ON public.kecamatan USING gist (geom);

-- INDEX : public.lahan_produktif_geom_gix
CREATE INDEX lahan_produktif_geom_gix ON public.lahan_produktif USING gist (geom);

-- INDEX : public.lahan_produktif_kelas_idx
CREATE INDEX lahan_produktif_kelas_idx ON public.lahan_produktif USING btree (kelas);

-- INDEX : public.mv_lahan_terpapar_kecamatan_kode_kec_jenis_bahaya_idx
CREATE INDEX mv_lahan_terpapar_kecamatan_kode_kec_jenis_bahaya_idx ON public.mv_lahan_terpapar_kecamatan USING btree (kode_kec, jenis_bahaya);

-- INDEX : public.mv_tutupan_kecamatan_geom_idx
CREATE INDEX mv_tutupan_kecamatan_geom_idx ON public.mv_tutupan_kecamatan USING gist (geom);

-- INDEX : public.permukiman_geom_gix
CREATE INDEX permukiman_geom_gix ON public.permukiman USING gist (geom);

-- INDEX : public.permukiman_kelas_idx
CREATE INDEX permukiman_kelas_idx ON public.permukiman USING btree (kelas);

-- INDEX : public.zona_bahaya_geom_gix
CREATE INDEX zona_bahaya_geom_gix ON public.zona_bahaya USING gist (geom);

-- INDEX : public.zona_jenis_skor_idx
CREATE INDEX zona_jenis_skor_idx ON public.zona_bahaya USING btree (jenis_bahaya, skor);

-- FK CONSTRAINT : public.kecamatan kecamatan_dataset_id_fkey
ALTER TABLE ONLY public.kecamatan
    ADD CONSTRAINT kecamatan_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.dataset_metadata(dataset_id);

-- FK CONSTRAINT : public.lahan_produktif lahan_produktif_dataset_id_fkey
ALTER TABLE ONLY public.lahan_produktif
    ADD CONSTRAINT lahan_produktif_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.dataset_metadata(dataset_id);

-- FK CONSTRAINT : public.penduduk_kecamatan penduduk_kecamatan_dataset_id_fkey
ALTER TABLE ONLY public.penduduk_kecamatan
    ADD CONSTRAINT penduduk_kecamatan_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.dataset_metadata(dataset_id);

-- FK CONSTRAINT : public.penduduk_kecamatan penduduk_kecamatan_kode_kec_fkey
ALTER TABLE ONLY public.penduduk_kecamatan
    ADD CONSTRAINT penduduk_kecamatan_kode_kec_fkey FOREIGN KEY (kode_kec) REFERENCES public.kecamatan(kode_kec) ON UPDATE CASCADE;

-- FK CONSTRAINT : public.permukiman permukiman_dataset_id_fkey
ALTER TABLE ONLY public.permukiman
    ADD CONSTRAINT permukiman_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.dataset_metadata(dataset_id);

-- FK CONSTRAINT : public.zona_bahaya zona_bahaya_dataset_id_fkey
ALTER TABLE ONLY public.zona_bahaya
    ADD CONSTRAINT zona_bahaya_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.dataset_metadata(dataset_id);

-- EVENT TRIGGER : .ogr_system_tables_event_trigger_for_metadata
CREATE EVENT TRIGGER ogr_system_tables_event_trigger_for_metadata ON sql_drop
   EXECUTE FUNCTION ogr_system_tables.event_trigger_function_for_metadata();

