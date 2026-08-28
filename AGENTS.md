# Project Rules

- Read `README.md` before making project changes.
- In `.Rmd` files, use `echo=FALSE` only when a chunk's primary purpose is drawing a graph or formatting a table and its code is overly long. Do not hide preprocessing or analysis code merely because it prints a table-like result.
- In `.Rmd` files, render tables with standard horizontal and vertical borders.
- After editing an `.Rmd` file, always re-knit it to verify and update its rendered output.
- Always generate rendered analysis outputs in the `output/` folder.
- In the LaTeX report, place table and figure captions below the content (never above).
- Treat `report/main.tex` and `report/main.pdf` as the curated, submission-ready report. Keep this report concise, coherent, and focused on the research questions, selected methods, essential results, and defensible conclusions.
- Treat rendered files in `output/`, source notebooks, and detailed `.Rmd` results as supporting material that documents code, experiments, diagnostics, sensitivity analyses, and reproducibility. They provide evidence for the curated report but are not themselves the main submission narrative.
- Transfer results from supporting analyses into the main report selectively and verify that all reported numbers, tables, figures, and interpretations remain consistent with the current analysis outputs.
