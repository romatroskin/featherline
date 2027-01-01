/// The HTML twins of Featherline's components: the same names, taking the
/// same arguments, that write a page out as text.
///
/// Nothing imports this by name. When a site is built, `package:featherline`
/// is made to mean this library, so a screen written for the app is
/// compiled against it unchanged.
library;

export 'src/twins.dart'
    hide
        Body,
        Site,
        SiteFont,
        SiteInfo,
        answered,
        pageData,
        recorded,
        renderSite,
        settledBody,
        siteName,
        siteOf,
        themeCss,
        writeBody,
        writeDocument;
