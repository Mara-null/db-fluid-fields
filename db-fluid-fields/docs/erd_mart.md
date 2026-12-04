erDiagram
    dim_well ||--o{ fact_fluid_analysis : "связан с"
    dim_lab ||--o{ fact_fluid_analysis : "связан с"
    dim_component ||--o{ fact_fluid_analysis : "связан с"
    
    fact_fluid_analysis {
        bigint analysis_id
        int component_key
        uuid sample_id
        int well_key
        int lab_key
        timestamptz analysis_date
        numeric density_kg_m3
        numeric viscosity_cp
        numeric saturation_pressure_mpa
        numeric gas_content_m3_m3
        numeric mol_fraction
    }
    dim_well {
        int well_key PK
        int well_id
        varchar field_name
        varchar region
        varchar reservoir
    }
    dim_lab {
        int lab_key PK
        int lab_id
        varchar name
        varchar city
        timestamptz valid_from
        timestamptz valid_to
        boolean is_current
        int version
    }
    dim_component {
        int component_key PK
        int component_id
        varchar name
    }