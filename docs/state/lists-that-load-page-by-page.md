# Lists that load page by page

```dart
final feed = paged((int? page) async {
  final result = await api.posts(page: page ?? 1);
  return Chunk(result.items, next: result.isLast ? null : (page ?? 1) + 1);
});

Page(title: 'Feed', [feed.list((post) => Tile(post.title))]);
```

The function gets the cursor of the page to load (null for the first) and
returns the items with the cursor of the next page. The cursor can be a page
number, a token or anything else. `feed.list` loads the next page as the end
scrolls into view, refreshes on pull-down, and shows loading and error
states for the first page and for further pages.

Narrowing what is shown

`repos.list(row, where: (r) => r.name.contains(filter()))` shows only the
loaded items that pass. It narrows what has been loaded so far, not what
the server has. When nothing loaded so far passes and there are pages
left, the list goes on by itself: it loads up to three more pages, and
if still nothing passes it says "Nothing found so far" with a "Search
further" button for the next three. It shows `empty:` only once the
pages have run out. A page that fails stops it, with Try again.

For a long list, let the server do the search instead: a filter in the
app has to fetch every page to say that nothing matches.

