# veonar.io

| | |
|---|---|
| `index.html`, `style.css` | The front page |
| `screenshot.*` | Its picture (`.webp`, `.png` or `.jpg`). Without one, the page leaves it out |
| `book/` | Settings and colors of the documentation, which [mdBook](https://rust-lang.github.io/mdBook/) makes from [`docs/`](../docs/README.md) and [`ROADMAP.md`](../ROADMAP.md) |
| `build.py` | Builds both, and checks every link |

To look at it on your computer (`sudo pacman -S mdbook` first):

```bash
site/build.py
python -m http.server --bind 127.0.0.1 --directory build/site 8000
```

Then open <http://127.0.0.1:8000>.

A new page in `docs/` also needs a line in [docs/README.md](../docs/README.md): the list at the side is made from it.

Nothing on the website comes from other companies: no fonts, statistics or cookies.
