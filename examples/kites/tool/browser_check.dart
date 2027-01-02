// Opens the written site in a real browser and uses it as a reader would:
//
//   dart run featherline_html:site tool/site.dart build/site
//   dart run featherline_html:site --js web/main.dart build/site/app.js
//   dart run tool/browser_check.dart build/site
//
// What the unit tests cannot say is here: that a page comes alive without
// changing, and that taps, typing, ticks and the width of the window do in
// the browser what they do in the app.
import 'dart:convert';
import 'dart:io';

import 'browser.dart';

int _failed = 0;

void check(String what, Object? got, Object? wanted) {
  final bool right = jsonEncode(got) == jsonEncode(wanted);
  stdout.writeln(
    '${right ? 'ok  ' : 'FAIL'} $what${right ? '' : '\n       got ${jsonEncode(got)}, wanted ${jsonEncode(wanted)}'}',
  );
  if (!right) {
    _failed++;
  }
}

Future<void> main(List<String> arguments) async {
  final String folder = arguments.firstOrNull ?? 'build/site';
  if (!File('$folder/index.html').existsSync() || !File('$folder/app.js').existsSync()) {
    stderr.writeln('No written site in $folder. Write it first: see the top of this file.');
    exit(2);
  }
  final String? chrome = findChrome();
  if (chrome == null) {
    stderr.writeln('No Chrome found. Set CHROME to where it is.');
    exit(2);
  }
  final HttpServer site = await serveFolder(folder);
  final String at = 'http://127.0.0.1:${site.port}';
  final Browser browser = await Browser.start(chrome);
  try {
    // The shop's server does not exist: nothing may reach for it unasked,
    // and what is asked of it is answered here.
    await browser.answer('https://shop.example/*', (String method, String url) {
      if (url.contains('/reviews')) {
        return '{"items":[{"who":"Asked for","said":"From the browser."}],"next":null}';
      }
      if (url.contains('/orders')) {
        return '{"number":1042}';
      }
      if (url.contains('/checkout')) {
        return '{"number":2042}';
      }
      if (url.contains('/session')) {
        return '{"token":"from-the-browser"}';
      }
      return '{"ok":true}';
    });
    // Counts every change made to a page from the moment it is read.
    await browser.first(
      'window.changes=0;document.addEventListener("DOMContentLoaded",()=>new MutationObserver(l=>window.changes+=l.length)'
      '.observe(document.querySelector("main"),{subtree:true,childList:true,attributes:true,characterData:true}))',
    );
    await browser.size(390, 760);

    // Coming alive.
    await browser.open('$at/');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check(
      'a page says what it is to those who do not open it',
      await browser.eval(
        '[document.querySelector("meta[name=description]").content,document.querySelector("link[rel=canonical]").href,'
        'document.querySelector("meta[property=\\"og:title\\"]").content]',
      ),
      <String>['Kites for light wind, made to order.', 'https://kites.example/', 'Kites'],
    );
    check('the home page comes alive without a change', await browser.eval('window.changes'), 0);
    check('and without asking the server for what it carries', browser.requests.length, 0);
    check(
      'three kites are listed',
      await browser.eval('document.querySelectorAll(".fl-tile-look .fl-press[href^=\\"/kites/\\"]").length'),
      3,
    );
    // The front page of a shop: a line that says what it is, a kite in the
    // air, each kite with its picture and its price.
    check(
      'the front page has its headline, a drawn kite, and a price and a picture for each kite',
      await browser.eval(
        '[document.body.textContent.includes("Kites for a light wind"),'
        '!!document.querySelector("svg[aria-label=\\"A white kite in the air\\"]"),'
        'document.querySelectorAll(".fl-tile-look svg").length,'
        '["€180","€240","€45"].every(p=>document.body.textContent.includes(p))]',
      ),
      <Object>[true, true, 3, true],
    );
    check(
      'on a phone the picture is under the words',
      await browser.eval(
        '(()=>{const g=document.querySelector(".fl-grid").children;'
        'return g[1].getBoundingClientRect().top>=g[0].getBoundingClientRect().bottom})()',
      ),
      true,
    );
    await browser.size(1200, 800);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check(
      'and beside them in a wide window, the two sharing a page wider than a phone',
      await browser.eval(
        '(()=>{const g=document.querySelector(".fl-grid").children,a=g[0].getBoundingClientRect(),b=g[1].getBoundingClientRect();'
        'return [b.left>=a.right, Math.abs(a.top-b.top)<1, document.querySelector(".fl-page").getBoundingClientRect().width>900]})()',
      ),
      <bool>[true, true, true],
    );
    await browser.size(390, 760);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    // A motion that follows the scroll: the quote is clear below the foot
    // of the window, and whole once the page is scrolled to it.
    check(
      'what follows its way into sight is in its first pose below the window',
      await browser.eval(
        '(()=>{const q=[...document.querySelectorAll(".fl-motion")].find(e=>e.textContent.includes("forecast"));'
        'return [CSS.supports("animation-timeline:scroll()"), getComputedStyle(q).opacity]})()',
      ),
      <Object>[true, '0'],
    );
    await browser.eval(
      '(()=>{const q=[...document.querySelectorAll(".fl-motion")].find(e=>e.textContent.includes("forecast"));'
      'window.scrollTo(0, window.scrollY + q.getBoundingClientRect().bottom - window.innerHeight + 40)})()',
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));
    check(
      'and at rest once the page is scrolled to it',
      await browser.eval(
        '(()=>{const q=[...document.querySelectorAll(".fl-motion")].find(e=>e.textContent.includes("forecast"));'
        'const out=[getComputedStyle(q).opacity, getComputedStyle(q).translate];window.scrollTo(0,0);return out})()',
      ),
      <String>['1', '0px'],
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    // The same in a browser with no scroll-driven animations, played here
    // by telling the page it is one: its script sets the motion to where
    // the scroll is.
    const String quote =
        'const q=[...document.querySelectorAll(".fl-motion")].find(e=>e.textContent.includes("forecast"));';
    check(
      'where the browser cannot follow the scroll, the page does: first pose below the window',
      await browser.eval(
        '(()=>{$quote document.documentElement.classList.add("fl-scrub");flScrub();'
        'return [getComputedStyle(q).animationPlayState, getComputedStyle(q).opacity]})()',
      ),
      <String>['paused', '0'],
    );
    await browser.eval(
      '(()=>{$quote let y=0;for(let n=q;n;n=n.offsetParent)y+=n.offsetTop;'
      'window.scrollTo(0, y - window.innerHeight + q.offsetHeight/2)})()',
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final Object? half = await browser.eval('(()=>{$quote return Number(getComputedStyle(q).opacity)})()');
    check('half in sight, it is part of the way', half is num && half > 0.3 && half < 0.7, true);
    await browser.eval(
      '(()=>{$quote let y=0;for(let n=q;n;n=n.offsetParent)y+=n.offsetTop;'
      'window.scrollTo(0, y - window.innerHeight + q.offsetHeight + 40)})()',
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));
    check(
      'and at rest once it is all in sight',
      await browser.eval(
        '(()=>{$quote const out=[getComputedStyle(q).opacity, getComputedStyle(q).translate];'
        'document.documentElement.classList.remove("fl-scrub");window.scrollTo(0,0);return out})()',
      ),
      <String>['1', '0px'],
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    // Typing: the list follows, the field keeps its text, its caret and the focus.
    await browser.click('.fl-field input');
    await browser.type('ren');
    await browser.until(
      'document.querySelectorAll(".fl-tile-look .fl-press[href^=\\"/kites/\\"]").length === 1',
      what: 'the list to be filtered',
    );
    check(
      'typing filters the list',
      await browser.eval('document.querySelector(".fl-tile-look .fl-press[href^=\\"/kites/\\"] p").textContent'),
      'Wren',
    );
    await browser.eval('document.querySelector(".fl-field input").setSelectionRange(1,1)');
    await browser.type('X');
    await browser.until('document.body.textContent.includes("No kite like that.")', what: 'the empty list');
    check(
      'the field keeps its text, its caret and the focus',
      await browser.eval(
        '(()=>{const i=document.querySelector(".fl-field input");return [i.value,i.selectionStart,document.activeElement===i]})()',
      ),
      <Object>['rXen', 2, true],
    );
    await browser.eval('(()=>{const i=document.querySelector(".fl-field input");i.select()})()');
    await browser.press('Tab');

    // A switch, and rows that stay the same rows.
    await browser.open('$at/');
    await browser.eval(
      'window.kept=document.querySelector(".fl-press[href=\\"/kites/heron\\"]").closest(".fl-tile-look")',
    );
    await browser.click('.fl-press[role=switch]');
    await browser.until(
      'document.querySelectorAll(".fl-tile-look .fl-press[href^=\\"/kites/\\"]").length < 3',
      what: 'the switch to filter',
    );
    check(
      'the switch is on',
      await browser.eval('document.querySelector(".fl-press[role=switch]").getAttribute("aria-checked")'),
      'true',
    );
    check(
      'a row that stays is the same element',
      await browser.eval(
        'window.kept===document.querySelector(".fl-press[href=\\"/kites/heron\\"]").closest(".fl-tile-look")',
      ),
      true,
    );

    // A link is a link.
    await browser.click('.fl-press[href="/kites/heron"]');
    await browser.until('location.pathname.startsWith("/kites/heron")', what: 'the kite\'s page');
    await browser.until('window.flTap');
    // The address changes before the page is shown: wait for the page.
    await browser.until('document.querySelector("h1").textContent === "Heron"', what: 'the kite\'s page to be shown');
    check('a row leads to its page', await browser.eval('document.querySelector("h1").textContent'), 'Heron');

    // The shop is tabs: each a page of its own, with the same links to the others.
    await browser.open('$at/');
    check(
      'the page at / is the first tab, and says which one it is',
      await browser.eval(
        '[...document.querySelectorAll(".fl-tabs .fl-tab")].map(t=>t.textContent+(t.hasAttribute("aria-current")?"*":"")+" "+new URL(t.href).pathname).join(", ")',
      ),
      'Shop* /shop, Order /order, Cart /cart, More /more',
    );
    // In a wide window the tabs are the site's header: its name, which
    // leads home, and the links; it stays at the top, on every page.
    check(
      'on a phone the name of the site is not in the tabs',
      await browser.eval('getComputedStyle(document.querySelector(".fl-brand")).display'),
      'none',
    );
    await browser.size(1200, 800);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check(
      'in a wide window the header has the name at its start and stays at the top',
      await browser.eval(
        '(()=>{const n=document.querySelector(".fl-tabs"),b=n.querySelector(".fl-brand");window.scrollTo(0,400);'
        'const out=[b.textContent,new URL(b.href).pathname,'
        'b.getBoundingClientRect().left<n.querySelector(".fl-tab").getBoundingClientRect().left,'
        'Math.round(n.getBoundingClientRect().top)];window.scrollTo(0,0);return out})()',
      ),
      <Object>['Kites', '/shop', true, 0],
    );
    check(
      'and the page does not say the name twice',
      await browser.eval('getComputedStyle(document.querySelector(".fl-page-top")).position'),
      'absolute',
    );
    await browser.open('$at/kites/heron/');
    check(
      'a page that is not a tab has the header too, with no tab marked',
      await browser.eval(
        '(()=>{const n=document.querySelector(".fl-tabs-wide");return [getComputedStyle(n).display,'
        'n.querySelector(".fl-brand").textContent,!!n.querySelector("[aria-current]"),document.querySelector("h1").textContent]})()',
      ),
      <Object>['flex', 'Kites', false, 'Heron'],
    );
    await browser.size(390, 760);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check(
      'which a phone does not show',
      await browser.eval('getComputedStyle(document.querySelector(".fl-tabs-wide")).display'),
      'none',
    );
    await browser.open('$at/');
    await browser.click('.fl-tab[href\$="/order"]');
    await browser.until('document.querySelector("h1").textContent === "Order"', what: 'the Order tab to open');
    check(
      'a tab is its own page',
      await browser.eval(
        '[location.pathname.replace(/\\/\$/,""),document.querySelector(".fl-tab[aria-current]").textContent]',
      ),
      <String>['/order', 'Order'],
    );

    // An order, made with the browser's own controls, asked about, and sent.
    await browser.until(
      'typeof window.flSet === "function" && typeof window.flTap === "function"',
      what: 'the page to come alive',
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await browser.eval(
      '(()=>{const s=document.querySelector("select[data-set]");s.value="1";s.dispatchEvent(new Event("change",{bubbles:true}))})()',
    );
    await browser.eval(
      '(()=>{const r=document.querySelectorAll(".fl-radio")[1];r.checked=true;r.dispatchEvent(new Event("change",{bubbles:true}))})()',
    );
    await browser.eval('document.querySelector(".fl-adjust .fl-press:last-child").click()');
    await browser.until(
      'document.body.textContent.includes("2 × Kestrel, medium, silk, 30 m of line")',
      what: 'the order to follow what was chosen',
    );
    await browser.eval(
      '[...document.querySelectorAll(".fl-button")].find(b=>b.textContent==="Place the order").click()',
    );
    await browser.until('document.querySelector("dialog.fl-dialog[open]")', what: 'the order to be asked about');
    check('nothing is sent before the answer', browser.requests.where((r) => r.url.contains('/orders')).length, 0);
    await browser.eval('document.querySelector(".fl-dialog-button.fl-primary").click()');
    await browser.until('document.body.textContent.includes("Order 1042 is placed")', what: 'the order to be placed');
    final List<({String method, String url, String? body})> orders = browser.requests
        .where((r) => r.method == 'POST' && r.url.contains('/orders'))
        .toList();
    check(
      'one order reached the server, with what was chosen',
      <Object?>[
        orders.length,
        (jsonDecode(orders.single.body ?? '{}') as Map<String, Object?>)['kite'],
        (jsonDecode(orders.single.body ?? '{}') as Map<String, Object?>)['count'],
      ],
      <Object?>[1, 'kestrel', 2],
    );
    check(
      'and a passing word says so',
      await browser.eval('(document.querySelector(".fl-toast")||{}).textContent'),
      'Order placed',
    );

    // What is not a tab is in a drawer, and choosing there goes to its page.
    await browser.open('$at/more/');
    await browser.until('typeof window.flTap === "function"', what: 'the page to come alive');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await browser.eval(
      '[...document.querySelectorAll(".fl-button")].find(b=>b.textContent==="Open the drawer").click()',
    );
    await browser.until('document.querySelector("dialog.fl-drawer[open]")', what: 'the drawer to open');
    check(
      'a drawer is at the side',
      await browser.eval(
        '(()=>{const r=document.querySelector("dialog.fl-drawer").getBoundingClientRect();return [r.left,r.top,r.right<innerWidth]})()',
      ),
      <Object>[0, 0, true],
    );
    await browser.eval(
      '[...document.querySelectorAll("dialog.fl-drawer .fl-press")].find(e=>e.textContent.includes("What flyers say")).click()',
    );
    await browser.until('location.pathname.replace(/\\/\$/,"") === "/reviews"', what: 'the drawer to lead to its page');

    // A form: errors when a field is left, and the answer reaching the server.
    await browser.open('$at/ask/');
    check(
      'no errors before anything is touched',
      await browser.eval('document.querySelectorAll(".fl-error").length'),
      0,
    );
    await browser.click('input[type=email]');
    await browser.type('not-an-address');
    await browser.press('Tab');
    await browser.until('document.querySelectorAll(".fl-error").length === 1', what: 'the email\'s error');
    check(
      'the email is marked',
      await browser.eval('document.querySelector("input[type=email]").getAttribute("aria-invalid")'),
      'true',
    );
    await browser.eval('document.querySelector("input[type=email]").select()');
    await browser.click('input[type=email]');
    await browser.eval('document.querySelector("input[type=email]").select()');
    await browser.type('ada@example.com');
    await browser.click('textarea');
    await browser.type('Does the Heron fly in rain?');
    await browser.click('.fl-button');
    await browser.until(
      'document.body.textContent.includes("Sent. We answer within a day.")',
      what: 'the form to be sent',
    );
    final List<({String method, String url, String? body})> posted = browser.requests
        .where((r) => r.method == 'POST' && r.url.contains('/questions'))
        .toList();
    check('one POST reached the server', posted.map((r) => r.url).toList(), <String>['https://shop.example/questions']);
    check(
      'with what was typed',
      (jsonDecode(posted.single.body ?? '{}') as Map<String, Object?>).values.toSet().containsAll(<String>{
        'ada@example.com',
        'Does the Heron fly in rain?',
      }),
      true,
    );

    // More of a list.
    await browser.open('$at/reviews/');
    final int shown = (await browser.eval('document.querySelectorAll(".fl-tile-look").length'))! as int;
    await browser.click('[data-tap]');
    await browser.until('document.querySelectorAll(".fl-tile-look").length === ${shown + 1}', what: 'more reviews');
    check('"Show more" asks for the next part', browser.requests.last.url.contains('/reviews?after='), true);

    // One of each.
    await browser.open('$at/parts/');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    check('the page of parts comes alive without a change', await browser.eval('window.changes'), 0);
    await browser.click('details[data-open] summary');
    await browser.until(
      'document.body.textContent.includes("Returns is open.")',
      what: 'the state to follow the accordion',
    );
    await browser.click('details:not([data-open]) summary');
    await browser.click('.fl-press[role=checkbox]');
    await browser.until(
      'document.querySelector(".fl-press[role=checkbox]").getAttribute("aria-checked") === "false"',
      what: 'the tick box',
    );
    check(
      'an accordion of the reader\'s stays as they left it',
      await browser.eval('document.querySelector("details:not([data-open])").open'),
      false,
    );
    check(
      'one bound to a state stays open',
      await browser.eval('document.querySelector("details[data-open]").open'),
      true,
    );
    check(
      'a callout that can be closed is there',
      await browser.eval('document.body.textContent.includes("Heads up")'),
      true,
    );
    await browser.click('.fl-press[aria-label="Close"]');
    await browser.until('!document.body.textContent.includes("Heads up")', what: 'the callout to close');
    check(
      'closing a callout takes it away',
      await browser.eval('document.body.textContent.includes("Payment failed")'),
      true,
    );

    // A component of the app's own: pressable, chosen, and styled by its states.
    check(
      'the chosen chip says so',
      await browser.eval('document.querySelector(".fl-press[aria-current]").getAttribute("aria-label")'),
      'Light',
    );
    await browser.click('.fl-press[aria-label="Strong"]');
    await browser.until(
      'document.querySelector(".fl-press[aria-current]").getAttribute("aria-label") === "Strong"',
      what: 'the chip to be chosen',
    );
    check(
      'and takes its chosen look',
      await browser.eval(
        '(()=>{const on=getComputedStyle(document.querySelector(".fl-press[aria-current] .fl-box")).backgroundColor,'
        'off=getComputedStyle(document.querySelector(".fl-press:not([aria-current]) .fl-box")).backgroundColor;return on!==off})()',
      ),
      true,
    );
    check(
      'what read the same state follows',
      await browser.eval('document.body.textContent.includes("StrongWind chosen")'),
      true,
    );

    // A component of Featherline's own that is one source for the app and the page.
    check(
      'a badge, from the same source as the app\'s, is as wide as its words and says them',
      await browser.eval(
        '(()=>{const b=[...document.querySelectorAll(".fl-meaning[aria-label]")].find(e=>e.getAttribute("aria-label")==="Overdue");'
        'const r=b.firstElementChild.getBoundingClientRect();return [b.getAttribute("role"),r.width<120,r.height>=20]})()',
      ),
      <Object>['img', true, true],
    );

    check(
      'a progress bar, from the same source, is filled as far as it says',
      await browser.eval(
        '(()=>{const m=document.querySelector(".fl-meaning[role=progressbar]");const t=m.firstElementChild.getBoundingClientRect();'
        'const f=m.querySelector(".fl-expanded").getBoundingClientRect();return [m.getAttribute("aria-valuetext"),Math.round(f.width/t.width*10)]})()',
      ),
      <Object>['40%', 4],
    );

    // A component with state of its own, a question put to the reader, and a passing word.
    await browser.click('.fl-press[aria-label="Landings: 0"]');
    await browser.until('document.querySelector(".fl-press[aria-label=\\"Landings: 1\\"]")', what: 'a tally to count');
    await browser.click('.fl-press[aria-label="Landings: 1"]');
    await browser.until(
      'document.querySelector(".fl-press[aria-label=\\"Landings: 2\\"]")',
      what: 'a tally to count again',
    );
    check(
      'each keeps its own count',
      await browser.eval('!!document.querySelector(".fl-press[aria-label=\\"Flights: 0\\"]")'),
      true,
    );
    await browser.click('.fl-press[aria-label="Strong"]');
    await browser.until('document.querySelector(".fl-press[aria-current]").getAttribute("aria-label") === "Strong"');
    check(
      'and keeps it when the page is written again',
      await browser.eval('!!document.querySelector(".fl-press[aria-label=\\"Landings: 2\\"]")'),
      true,
    );
    await browser.eval('[...document.querySelectorAll(".fl-press[aria-label=\\"Clear\\"]")][1].click()');
    await browser.until('document.querySelector("dialog.fl-dialog[open]")', what: 'the question');
    check(
      'a question is asked in a dialog',
      await browser.eval('document.querySelector("dialog.fl-dialog p").textContent'),
      'Clear Landings?',
    );
    await browser.eval('document.querySelector(".fl-dialog-button.fl-secondary").click()');
    await Future<void>.delayed(const Duration(milliseconds: 150));
    check(
      'saying no leaves things as they were',
      await browser.eval(
        '!!document.querySelector(".fl-press[aria-label=\\"Landings: 2\\"]") && !document.querySelector("dialog")',
      ),
      true,
    );
    await browser.eval('[...document.querySelectorAll(".fl-press[aria-label=\\"Clear\\"]")][1].click()');
    await browser.until('document.querySelector("dialog.fl-dialog[open]")', what: 'the question again');
    await browser.eval('document.querySelector(".fl-dialog-button.fl-danger").click()');
    await browser.until(
      'document.querySelector(".fl-press[aria-label=\\"Landings: 0\\"]")',
      what: 'the count to clear',
    );
    check(
      'saying yes does it, and a passing word says so',
      await browser.eval('(document.querySelector(".fl-toast")||{}).textContent'),
      'Landings cleared',
    );

    check(
      'a message is its words in the middle, from the same source as the app',
      await browser.eval(
        '(()=>{const m=document.querySelector(".fl-scroll-center");const h=m.querySelector(".fl-heading");const r=h.getBoundingClientRect(),p=m.getBoundingClientRect();'
        'return [h.textContent,getComputedStyle(h).textAlign,Math.abs((r.left+r.right)/2-(p.left+p.right)/2)<2,!!m.querySelector(".fl-press[aria-label=\\"Count one\\"]")]})()',
      ),
      <Object>['No kites flown yet', 'center', true, true],
    );

    // A ring with words in its middle, shrunk to fit, and a number stepped by its buttons and by the arrow keys.
    check(
      'a ring says how far along it is, and its words are made to fit inside it',
      await browser.eval(
        '(()=>{const r=document.querySelector("[aria-label=\\"Lines rigged\\"]");const f=r.querySelector(".fl-fit");const c=f.firstElementChild.getBoundingClientRect(),b=f.getBoundingClientRect();'
        'return [r.getAttribute("aria-valuetext"),c.width<=b.width+0.5,c.left>=b.left-0.5,!!r.querySelector("svg")]})()',
      ),
      <Object>['50%', true, true, true],
    );
    await browser.eval('document.querySelector(".fl-adjust .fl-press:last-child").click()');
    await browser.until(
      'document.querySelector(".fl-adjust").getAttribute("aria-valuetext") === "3"',
      what: 'the stepper to raise',
    );
    await browser.eval(
      '(()=>{const a=document.querySelector(".fl-adjust");a.focus();a.dispatchEvent(new KeyboardEvent("keydown",{key:"ArrowUp",bubbles:true}))})()',
    );
    await browser.until(
      'document.querySelector(".fl-adjust").getAttribute("aria-valuetext") === "4"',
      what: 'the arrow key to raise',
    );
    check(
      'a stepper stops at its end, and the ring follows it',
      await browser.eval(
        '[document.querySelector(".fl-adjust").hasAttribute("data-raise"),document.querySelector("[aria-label=\\"Lines rigged\\"]").getAttribute("aria-valuetext")]',
      ),
      <Object>[false, '100%'],
    );

    // Shadows: several at once, and one that falls inside the box.
    check(
      'a look has two shadows at once, and one that falls inside',
      await browser.eval(
        '(()=>{const of=t=>getComputedStyle([...document.querySelectorAll(".fl-styled")].find(e=>e.textContent===t)).boxShadow;'
        'return [of("Two shadows").split("rgb").length-1,of("Pressed in").includes("inset")]})()',
      ),
      <Object>[2, true],
    );

    // A number that follows a drag: the pointer's, along its axis; let go,
    // it rests on a stop, which the app is told.
    Future<void> point(String kind, num dx, {num dy = 0}) => browser.eval(
      '(()=>{const e=document.querySelector(".fl-pull"),r=e.getBoundingClientRect();'
      'e.dispatchEvent(new PointerEvent("$kind",{bubbles:true,cancelable:true,pointerId:7,button:0,'
      'clientX:r.left+20+$dx,clientY:r.top+10+$dy}))})()',
    );
    Future<Object?> tray() => browser.eval(
      '[document.querySelector(".fl-pull").textContent.slice(0,17).trim(),'
      '[...document.querySelectorAll(".fl-caption")].map(e=>e.textContent).find(t=>t.includes("tray"))]',
    );
    await point('pointerdown', 0);
    await point('pointermove', 40);
    check('what is dragged follows the pointer', await tray(), <String>['Pulled 40 of 120', 'The tray is in']);
    await point('pointermove', 90);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await point('pointerup', 90);
    // It eases to its stop: the app knows at once where it will rest, and
    // the number is there a moment later.
    check(
      'let go, the app knows its stop at once',
      await browser.eval(
        '[...document.querySelectorAll(".fl-caption")].map(e=>e.textContent).find(t=>t.includes("tray"))',
      ),
      'The tray is out',
    );
    await browser.until(
      'document.querySelector(".fl-pull").textContent.startsWith("Pulled 120 of 120")',
      what: 'the number to ease to its stop',
    );
    check('and it comes to rest on the nearest stop', await tray(), <String>['Pulled 120 of 120', 'The tray is out']);
    // A real drag ends in a press, which is not the app's: the page waits a moment for it.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await browser.click('.fl-press[aria-label="Push it back"]');
    await browser.until(
      'document.querySelector(".fl-pull").textContent.startsWith("Pulled 0 of 120")',
      what: 'the number to ease back',
    );
    check('the app sends it back', await tray(), <String>['Pulled 0 of 120', 'The tray is in']);
    // Across its axis is the page's to scroll: nothing is pulled.
    await point('pointerdown', 0);
    await point('pointermove', 2, dy: 40);
    await point('pointermove', 60, dy: 80);
    await point('pointerup', 60, dy: 80);
    check('a drag across it pulls nothing', await tray(), <String>['Pulled 0 of 120', 'The tray is in']);

    // Choosing, with the browser's own controls, and a table put in order by a heading.
    await browser.eval(
      '(()=>{const s=document.querySelector("select[data-set]");s.value="2";s.dispatchEvent(new Event("change",{bubbles:true}))})()',
    );
    await browser.until('document.body.textContent.includes("Chosen: l,")', what: 'the select to choose');
    await browser.eval(
      '(()=>{const r=document.querySelectorAll(".fl-radio")[1];r.checked=true;r.dispatchEvent(new Event("change",{bubbles:true}))})()',
    );
    await browser.until('document.body.textContent.includes("Chosen: l, silk,")', what: 'the radio to choose');
    await browser.eval('[...document.querySelectorAll(".fl-segment")].find(e=>e.textContent==="Grid").click()');
    await browser.until('document.body.textContent.includes("Chosen: l, silk, grid,")', what: 'the segment to choose');
    await browser.eval(
      '(()=>{const r=document.querySelector("input[type=range]");r.value="45";r.dispatchEvent(new Event("input",{bubbles:true}))})()',
    );
    await browser.until('document.body.textContent.includes("grid, 45 m")', what: 'the range to move');
    check(
      'what was chosen shows in each control after the page is written again',
      await browser.eval(
        '[document.querySelector("select[data-set]").value,document.querySelectorAll(".fl-radio")[1].checked,'
        'document.querySelector(".fl-segment[aria-checked=true]").textContent,document.querySelector(".fl-slider output").textContent]',
      ),
      <Object>['2', true, 'Grid', '45 m'],
    );
    check(
      'a table is a table, with its columns named',
      await browser.eval(
        '[document.querySelector("table.fl-table").getAttribute("aria-label"),[...document.querySelectorAll(".fl-table th")].map(e=>e.textContent.trim()).join("|"),document.querySelector(".fl-table tbody tr td").textContent]',
      ),
      <Object>['Kites in stock', 'Kite|For|In stock', 'Heron'],
    );
    await browser.eval('[...document.querySelectorAll(".fl-table .fl-sort")][1].click()');
    await browser.until(
      'document.querySelector(".fl-table th[aria-sort=ascending]")',
      what: 'the table to be put in order',
    );
    check(
      'a heading puts the rows in order',
      await browser.eval(
        '[...document.querySelectorAll(".fl-table tbody tr")].map(r=>r.lastElementChild.textContent).join(",")',
      ),
      '3,7,12',
    );
    await browser.eval('[...document.querySelectorAll(".fl-table .fl-sort")][1].click()');
    await browser.until(
      'document.querySelector(".fl-table th[aria-sort=descending]")',
      what: 'the order to turn round',
    );
    check(
      'and again turns the order round',
      await browser.eval(
        '[...document.querySelectorAll(".fl-table tbody tr")].map(r=>r.lastElementChild.textContent).join(",")',
      ),
      '12,7,3',
    );

    // A carousel is a strip that stops at each; what is behind a row is under a mark at its end.
    check(
      'a carousel scrolls sideways and stops at each of its things',
      await browser.eval(
        '(()=>{const p=document.querySelector(".fl-pager");const s=getComputedStyle(p);return [p.getAttribute("aria-label"),p.children.length,s.scrollSnapType.startsWith("x"),p.scrollWidth>p.clientWidth]})()',
      ),
      <Object>['Kites', 3, true, true],
    );
    // It says which is in sight: scrolled, the app is told and the dots follow; named by the app, it goes there.
    await browser.eval(
      '(()=>{const p=document.querySelector(".fl-pager");p.scrollTo({left:p.children[1].getBoundingClientRect().left-p.getBoundingClientRect().left})})()',
    );
    await browser.until(
      '[...document.querySelectorAll(".fl-caption")].some(e=>e.textContent==="In sight: Kestrel")',
      what: 'the app to be told which kite is in sight',
    );
    check(
      'a carousel tells the app which of its things is in sight, and its dots follow',
      await browser.eval('[...document.querySelectorAll(".fl-dots .fl-dot")].map(d=>d.classList.contains("fl-on"))'),
      <bool>[false, true, false],
    );
    await browser.click('.fl-press[aria-label="Show the Wren"]');
    await browser.until(
      '(()=>{const p=document.querySelector(".fl-pager");return p.children[2].getBoundingClientRect().right<=p.getBoundingClientRect().right+2})()',
      what: 'the carousel to go to the kite the app named',
    );
    check(
      'and goes to the one the app names',
      await browser.eval(
        '[[...document.querySelectorAll(".fl-caption")].some(e=>e.textContent==="In sight: Wren"),'
        '[...document.querySelectorAll(".fl-dots .fl-dot")].map(d=>d.classList.contains("fl-on")).indexOf(true)]',
      ),
      <Object>[true, 2],
    );
    await browser.eval('document.querySelector(".fl-swipe-more>summary").click()');
    await browser.eval('[...document.querySelectorAll(".fl-swipe-action")].find(e=>e.textContent==="Archive").click()');
    await browser.until(
      'document.querySelector(".fl-press[aria-current]").getAttribute("aria-label") === "Steady"',
      what: 'the row\'s action to run',
    );

    // A hint is in the page, hidden until the pointer rests or the keyboard arrives; a menu opens beside its button.
    check(
      'a tooltip is words beside its control, said to a screen reader and hidden until wanted',
      await browser.eval(
        '(()=>{const p=document.querySelector(".fl-rest>.fl-panel[role=tooltip]");return [p.textContent,getComputedStyle(p).visibility,'
        'document.querySelector(".fl-rest [aria-description]").getAttribute("aria-description")]})()',
      ),
      <String>['Opens the wind chart', 'hidden', 'Opens the wind chart'],
    );
    await browser.click('.fl-press[aria-label="Wind"]');
    await browser.until('document.querySelector(".fl-anchored.fl-open .fl-panel")', what: 'the menu to open');
    check(
      'a menu is a named list under its button, with what cannot be chosen marked',
      await browser.eval(
        '(()=>{const p=document.querySelector(".fl-anchored.fl-open .fl-panel"),b=document.querySelector(".fl-press[aria-label=\\"Wind\\"]").getBoundingClientRect(),r=p.getBoundingClientRect();'
        'return [p.querySelector("[role=group]").getAttribute("aria-label"),p.querySelectorAll(".fl-press").length,p.querySelectorAll(".fl-press[aria-disabled]").length,r.top>=b.bottom,Math.abs(r.left-b.left)<1,r.right<=innerWidth]})()',
      ),
      <Object>['Wind', 5, 1, true, true, true],
    );
    await browser.eval('document.body.dispatchEvent(new KeyboardEvent("keydown",{key:"Escape",bubbles:true}))');
    await browser.until('!document.querySelector(".fl-anchored.fl-open")', what: 'Escape to close the menu');
    await browser.click('.fl-press[aria-label="Wind"]');
    await browser.until('document.querySelector(".fl-anchored.fl-open .fl-panel")', what: 'the menu to open again');
    await browser.eval('document.querySelector("h1").click()');
    await browser.until('!document.querySelector(".fl-anchored.fl-open")', what: 'a press outside to close the menu');
    await browser.click('.fl-press[aria-label="Wind"]');
    await browser.until(
      'document.querySelector(".fl-anchored.fl-open .fl-panel")',
      what: 'the menu to open a third time',
    );
    await browser.eval(
      '[...document.querySelectorAll(".fl-anchored.fl-open .fl-panel .fl-press")].find(e=>e.textContent==="Strong").click()',
    );
    await browser.until('!document.querySelector(".fl-anchored.fl-open")', what: 'choosing to close the menu');
    check(
      'choosing from a menu does what the item says',
      await browser.eval('document.querySelector(".fl-press[aria-current]").getAttribute("aria-label")'),
      'Strong',
    );

    // A sheet is the browser's dialog, and answers with what it was closed with.
    await browser.click('.fl-press[aria-label="Choose a wind"]');
    await browser.until('document.querySelector("dialog.fl-sheet[open]")', what: 'the sheet to open');
    check(
      'a sheet shows what it was given',
      await browser.eval('document.querySelector("dialog.fl-sheet .fl-heading").textContent'),
      'Which wind today?',
    );
    await browser.eval(
      '[...document.querySelectorAll("dialog.fl-sheet .fl-press")].find(e=>e.textContent.includes("Steady")).click()',
    );
    await browser.until('!document.querySelector("dialog.fl-sheet")', what: 'the sheet to close');
    check(
      'and its answer comes back to what opened it',
      await browser.eval('document.querySelector(".fl-press[aria-current]").getAttribute("aria-label")'),
      'Steady',
    );
    await browser.click('.fl-press[aria-label="Choose a wind"]');
    await browser.until('document.querySelector("dialog.fl-sheet[open]")', what: 'the sheet to open again');
    await browser.eval(
      'document.querySelector("dialog.fl-sheet").dispatchEvent(new Event("cancel",{cancelable:true}))',
    );
    await browser.until('!document.querySelector("dialog.fl-sheet")', what: 'Escape to close the sheet');
    check(
      'closed with Escape it answers nothing, and nothing changes',
      await browser.eval('document.querySelector(".fl-press[aria-current]").getAttribute("aria-label")'),
      'Steady',
    );

    // A drawing is shapes in the page, and is drawn again when its state changes.
    check(
      'a drawing is an SVG with what it shows said',
      await browser.eval('document.querySelector("svg.fl-draw[role=img]").getAttribute("aria-label")'),
      '40 percent',
    );
    final Object? before = await browser.eval(
      'document.querySelector("svg.fl-draw[role=img] path:last-child").getAttribute("d")',
    );
    await browser.click('.fl-press[role=checkbox]');
    await browser.until(
      'document.querySelector("svg.fl-draw[role=img]").getAttribute("aria-label") === "75 percent"',
      what: 'the ring to follow the tick box',
    );
    check(
      'and its shapes change with the state',
      await browser.eval('document.querySelector("svg.fl-draw[role=img] path:last-child").getAttribute("d")') != before,
      true,
    );
    check(
      'still drawn as SVG after the change',
      await browser.eval('document.querySelector("svg.fl-draw[role=img] path").namespaceURI'),
      'http://www.w3.org/2000/svg',
    );

    // Movement the browser runs by itself.
    check(
      'a motion is running keyframes',
      await browser.eval('getComputedStyle(document.querySelector(".fl-motion")).animationName.startsWith("m")'),
      true,
    );
    await browser.until(
      'getComputedStyle(document.querySelector(".fl-motion")).opacity === "1"',
      what: 'what came in to be fully there',
    );

    // By the width there is.
    const String narrow =
        '[...document.querySelectorAll(".fl-adaptive .fl-layout")].map(e=>getComputedStyle(e).display!=="none")';
    check('a narrow window shows the narrow layout', await browser.eval(narrow), <bool>[true, false]);
    await browser.size(1000, 760);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check('a wide one shows the wide layout', await browser.eval(narrow), <bool>[false, true]);

    // In a page kept to a readable width there is room for one pane; given
    // the whole window, there is room for two.
    await browser.eval('document.querySelector(".fl-page").style.maxWidth="640px"');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check(
      'in a page as wide as its words, panes take turns',
      await browser.eval(
        '[...document.querySelectorAll(".fl-panes .fl-layout")].map(e=>getComputedStyle(e).display!=="none")',
      ),
      <bool>[true, false],
    );
    await browser.eval('document.querySelector(".fl-page").style.maxWidth="none"');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check(
      'two panes are side by side in a wide window',
      await browser.eval(
        '(()=>{const p=[...document.querySelectorAll(".fl-panes .fl-layout")].map(e=>getComputedStyle(e).display!=="none");'
        'const b=[...document.querySelectorAll(".fl-panes .fl-from-expanded .fl-box")].map(e=>e.getBoundingClientRect());'
        'return [p, b.length===2 && b[0].right<=b[1].left && Math.abs(b[0].top-b[1].top)<1]})()',
      ),
      <Object>[
        <bool>[false, true],
        true,
      ],
    );
    await browser.size(390, 760);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    check(
      'and one at a time in a narrow one',
      await browser.eval(
        '[...document.querySelectorAll(".fl-panes .fl-layout")].map(e=>getComputedStyle(e).display!=="none")',
      ),
      <bool>[true, false],
    );

    // A list put in order by hand: each row has a grip, which takes the
    // arrow keys and the pointer; the app is told, and the row stays itself.
    await browser.open('$at/bag/');
    await browser.until('!!window.flSet', what: 'the packing list to be live');
    Future<Object?> packed() =>
        browser.eval('[...document.querySelectorAll(".fl-move-row")].map(r=>r.textContent.trim()).join(",")');
    check('the list is in the order the app has it', await packed(), 'Kite,Line,Gloves,Sunglasses,Repair tape');
    await browser.eval(
      '(()=>{const g=document.querySelector(".fl-grip");g.focus();window.flFirst=g.closest(".fl-move-row");'
      'g.dispatchEvent(new KeyboardEvent("keydown",{key:"ArrowDown",bubbles:true,cancelable:true}))})()',
    );
    check(
      'the down arrow on a grip moves its row one place, and the keyboard stays with it',
      await browser.eval(
        '[[...document.querySelectorAll(".fl-move-row")].map(r=>r.textContent.trim()).join(","),'
        'document.activeElement.closest(".fl-move-row")===window.flFirst,window.flFirst.isConnected]',
      ),
      <Object>['Line,Kite,Gloves,Sunglasses,Repair tape', true, true],
    );
    await browser.eval(
      '(()=>{const g=[...document.querySelectorAll(".fl-grip")],at=e=>{const r=e.getBoundingClientRect();return {clientX:r.left+r.width/2,clientY:r.top+r.height/2}};'
      'const ev=(k,e,dy)=>{const p=at(e);p.clientY+=dy||0;g[4].dispatchEvent(new PointerEvent(k,{bubbles:true,cancelable:true,pointerId:9,button:0,...p}))};'
      'ev("pointerdown",g[4]);ev("pointermove",g[3],-2);ev("pointermove",g[2],-2);ev("pointerup",g[2],-2)})()',
    );
    check(
      'a row dragged by its grip past two others lands before them',
      await packed(),
      'Line,Kite,Repair tape,Gloves,Sunglasses',
    );

    // The shop as a shop: a cart the browser keeps, a checkout behind a
    // sign-in, and the customer's own order.
    await browser.open('$at/kites/heron/');
    await browser.until('!!window.flGo', what: 'the kite to be live');
    await browser.eval('localStorage.clear()');
    await browser.open('$at/kites/heron/');
    await browser.until('!!window.flGo', what: 'the kite to be live');
    await browser.click('.fl-press[aria-label="Add to cart"]');
    await browser.click('.fl-press[aria-label="Add to cart"]');
    await browser.until(
      'document.querySelector(".fl-tab[href\$=\\"/cart\\"]").textContent==="Cart (2)"',
      what: 'the tab to say how many are in the cart',
    );
    await browser.open('$at/cart/');
    await browser.until('!!window.flGo', what: 'the cart to be live');
    await browser.until(
      'document.querySelector("main").textContent.includes("2 × €180")',
      what: 'the cart the browser kept to be shown',
    );
    check(
      'the cart is kept by the browser: it is there on another page, loaded afresh',
      await browser.eval(
        '[document.querySelector(".fl-tab[aria-current]").textContent,document.querySelector("main").textContent.includes("€360")]',
      ),
      <Object>['Cart (2)', true],
    );
    await browser.click('.fl-press[aria-label="One fewer Heron"]');
    await browser.until('document.querySelector("main").textContent.includes("1 × €180")', what: 'one fewer');
    await browser.click('.fl-press[aria-label="Check out"]');
    await browser.until('document.querySelector("h1").textContent === "Sign in"', what: 'the sign-in to show');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check(
      'the checkout needs a customer: the sign-in is written in its place, at its address',
      await browser.eval('[location.pathname.replace(/\\/\$/,""),document.title]'),
      <String>['/checkout', 'Sign in · Kites'],
    );
    await browser.click('.fl-field input');
    await browser.type('Ada');
    await browser.click('.fl-field input[type=email]');
    await browser.type('ada@example.com');
    await browser.click('.fl-press[aria-label="Sign in"]');
    await browser.until('document.querySelector("h1").textContent === "Check out"', what: 'the checkout to show');
    check(
      'signed in, the same address is the checkout, and the title says so',
      await browser.eval('[location.pathname.replace(/\\/\$/,""),document.title]'),
      <String>['/checkout', 'Check out · Kites'],
    );
    for (final (int at, String text) in <(int, String)>[(0, 'Quay 4'), (1, 'Whitby'), (2, 'YO21')]) {
      await browser.eval('document.querySelectorAll("main .fl-field input")[$at].focus()');
      await browser.type(text);
    }
    await browser.click('.fl-press[aria-label="Place the order"]');
    await browser.until('document.querySelector("h1").textContent === "Order 2042"', what: 'the order to be placed');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check(
      'the order has its own page, which the host has no file for, and the cart is empty',
      await browser.eval(
        '[/^\\/orders\\/\\d+\$/.test(location.pathname),document.querySelector("main").textContent.includes("To Quay 4, Whitby"),'
        'document.querySelector(".fl-tab[href\$=\\"/cart\\"]").textContent]',
      ),
      <Object>[true, true, 'Cart'],
    );
    await browser.open('$at/account/');
    await browser.until('!!window.flGo', what: 'the account to be live');
    await browser.until('document.querySelector("h1").textContent === "Account"', what: 'the customer to be known');
    check(
      'the customer and their order are kept: the account page, loaded afresh, is theirs',
      await browser.eval(
        '[document.querySelector("main").textContent.includes("Ada"),document.querySelectorAll(".fl-tile-look .fl-press[href^=\\"/orders/\\"]").length]',
      ),
      <Object>[true, 1],
    );
    await browser.click('.fl-press[aria-label="Sign out"]');
    await browser.until(
      'document.querySelector("h1").textContent === "Sign in"',
      what: 'signing out to hide the account',
    );
    await browser.eval('localStorage.clear()');

    // Going from page to page of the site loads nothing: the page is
    // written where the reader is, and the app goes on with what it knew.
    await browser.open('$at/');
    await browser.until('!!window.flGo', what: 'the front page to be live');
    await browser.eval('window.flStayed=1');
    await browser.click('.fl-field input');
    await browser.type('ren');
    await browser.until(
      'document.querySelectorAll(".fl-tile-look .fl-press[href^=\\"/kites/\\"]").length===1',
      what: 'the list to follow what was typed',
    );
    // Where the reader was when the link was pressed.
    await browser.eval('addEventListener("click",()=>{window.flLeftAt=Math.round(scrollY)},{capture:true,once:true})');
    await browser.click('.fl-press[href="/kites/wren"]');
    await browser.until('document.querySelector("h1").textContent === "Wren"', what: 'the kite to be shown');
    // The page fades in, and takes no press while it does.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check(
      'a link shows its page without loading it: the address, the title and the way back are that page\'s',
      await browser.eval(
        '[window.flStayed,location.pathname.replace(/\\/\$/,""),document.title,'
        'document.querySelector(".fl-back").getAttribute("href"),Math.round(scrollY),'
        'document.querySelector("link[rel=canonical]").getAttribute("href")]',
      ),
      <Object>[1, '/kites/wren', 'Wren · Kites', '/', 0, 'https://kites.example/kites/wren'],
    );
    check(
      'what was asked for was the little the page needs, not the page',
      await browser.eval(
        '(()=>{const asked=performance.getEntriesByType("resource").map(e=>new URL(e.name).pathname);'
        'return [asked.includes("/kites/wren/page.json"),asked.some(p=>p.replace(/\\/\$/,"")==="/kites/wren")]})()',
      ),
      <bool>[true, false],
    );
    await browser.click('.fl-back');
    await browser.until('document.querySelector("h1").textContent === "Kites"', what: 'the front page to be back');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check(
      'the way back is the browser\'s: the page is where it was left, and the app kept what was typed',
      await browser.eval(
        '[window.flStayed,location.pathname,document.querySelector("[data-input]").value,'
        'document.querySelectorAll(".fl-tile-look .fl-press[href^=\\"/kites/\\"]").length,'
        'window.flLeftAt>0&&Math.round(scrollY)===window.flLeftAt,'
        '!!document.querySelector(".fl-back"),document.title]',
      ),
      <Object>[1, '/', 'ren', 1, true, false, 'Kites'],
    );
    await browser.eval('history.forward()');
    await browser.until('document.querySelector("h1").textContent === "Wren"', what: 'Forward to show the kite');
    // The page fades in, and takes no press while it does.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check('Forward goes on, still without a load', await browser.eval('window.flStayed'), 1);
    await browser.click('.fl-press[href\$="/order"]');
    await browser.until('document.querySelector("h1").textContent === "Order"', what: 'the order page to be shown');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    check(
      'a tab reached this way is marked, and has no way back',
      await browser.eval(
        '[window.flStayed,document.querySelector(".fl-tab[aria-current]").textContent,!!document.querySelector(".fl-back")]',
      ),
      <Object>[1, 'Order', false],
    );

    check('nothing was thrown, and nothing logged as an error', browser.errors, <String>[]);

    // Last, since the page it ends on is not one of the site's.
    // What the app has no screen for is the browser's to load.
    await browser.eval(
      '(()=>{const a=document.createElement("a");a.href="/robots.txt";a.id="out";a.textContent="map";document.querySelector("main").prepend(a)})()',
    );
    await browser.click('#out');
    await browser.until('location.pathname === "/robots.txt"', what: 'the browser to load what is not a page');
  } finally {
    await browser.close();
    await site.close(force: true);
  }
  if (_failed > 0) {
    stderr.writeln('$_failed did not hold.');
    exit(1);
  }
  stdout.writeln('All as it should be.');
}
