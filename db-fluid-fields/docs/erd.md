erDiagram
    field ||--o{ well : "имеет"
    field ||--o{ reservoir : "имеет"
    well ||--o{ fluid_sample : "отбирает"
    reservoir ||--o{ fluid_sample : "принадлежит"
    fluid_sample ||--o{ lab_analysis : "анализируется"
    fluid_sample ||--o{ sample_component : "содержит"
    lab ||--o{ lab_analysis : "выполняет"
    component ||--o{ sample_component : "входит в"