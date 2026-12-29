* A list filtered with `where:` no longer stops dead when nothing loaded
  so far passes the filter and there are pages left. It loads up to three
  more pages by itself, then says "Nothing found so far" and offers to
  search further; `empty:` shows only when the pages have run out. The two
  texts are `nothingFoundSoFar` and `searchFurther` in
  `FeatherlineStrings`, in English and Spanish.
