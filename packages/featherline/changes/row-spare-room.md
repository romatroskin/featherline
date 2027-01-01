* **Fixed: a short text in a row beside a `Spacer` or an `Expanded`.**
  `Row([Text('Total'), Spacer(), Text('€360')])` put the price two thirds
  along the row: each text was given a share of the room and left most of
  it empty. A text that does not fill its share is now as wide as it is,
  and what stretches takes the rest, so the price is at the end, as it
  already was on a page. A long text still wraps in its share.
