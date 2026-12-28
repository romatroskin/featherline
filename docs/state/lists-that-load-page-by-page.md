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
the server has: the next page is asked for when the user scrolls near the
end of the rows, so a filter that leaves no rows leaves nothing to scroll
and no further page is loaded by itself. With more pages to come
(`repos.hasMore`), say so and offer a button that calls
`repos.loadMore()`, or let the server do the search.

