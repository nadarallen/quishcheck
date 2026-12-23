# Sources for the bundled data

All sources were accessed on **2026-12-23**. No file contains personal data.

| File | Entries | Origin | Licence |
|---|---|---|---|
| `public_suffix_list.dat` | 6,953 rules | Public Suffix List, ICANN section | MPL-2.0 |
| `test_psl.txt` | 78 `checkPublicSuffix` lines | Public Suffix List tests | CC0 1.0 (public domain) |
| `confusables_subset.txt` | 1,855 mappings | Unicode 18.0.0 | Unicode terms of use |
| `brands.json` | 85 brands, 127 domains | Hand-curated, sources below | Facts, project licence |
| `shorteners.txt` | 40 | Hand-curated, sources below | Facts, project licence |
| `risky_tlds.txt` | 27 | Cybercrime Information Center | Facts, cited below |
| `lure_keywords.json` | 52 `url`, 45 `upi` | Hand-curated | Project licence |
| `upi_handles.txt` | 40 | BHIM, Google, PhonePe and Paytm pages | Facts, **UNVERIFIED list** |

## public_suffix_list.dat
- Commit `fe28800c4579a7f3e65de62170b99e847a0c4f8e`, dated 2026-12-22, version `2026-12-22_15-21-24_UTC`.
- URL: https://raw.githubusercontent.com/publicsuffix/list/fe28800c4579a7f3e65de62170b99e847a0c4f8e/public_suffix_list.dat
- The copy at https://publicsuffix.org/list/public_suffix_list.dat named the same version and commit on the access date.
- Changes made: removed the private section, and removed the comments inside the ICANN section because they name registry contacts and their email addresses. Added one comment line saying so. The licence header, the BEGIN/END markers and all rules, in their original order, are unchanged.
- 446 rules are non-ASCII, so the generator must convert them to ASCII.

## test_psl.txt
- URL: https://raw.githubusercontent.com/publicsuffix/list/fe28800c4579a7f3e65de62170b99e847a0c4f8e/tests/test_psl.txt (same commit)
- Unmodified. The four `uk.com` cases (lines 35 to 38) need the private section, so the tests must leave them out.
- It has no `kawasaki.jp` or `co.in` cases. Those are written by hand and must not be attributed to this file.

## confusables_subset.txt
- URL: https://www.unicode.org/Public/security/latest/confusables.txt, version 18.0.0, dated 2026-08-06, 01:05:35 GMT.
- Terms: https://www.unicode.org/terms_of_use.html
- Changes made: kept only the mappings whose whole target is ASCII letters, digits, `.` or `-` (1,855 of 6,712), removed the blank lines and the `total` footer, and added two comment lines saying so. Kept data lines are unchanged.
- Targets are case-sensitive and include `m` to `rn`, `0` to `O`, `1` to `l` and `I` to `l`. Apply the skeleton to both the host and the brand domain, then lower-case.

## brands.json
Some entries also carry `names`: the brand's own official name (and, for Union Bank of India, its short form "Union Bank"), used only to match a UPI payee name as whole words. They are factual names of brands already in the file, confirmed by the same sources as their domains below, and add no domains, handles or tokens. Entries with `names`: `sbi`, `pnb`, `axis-bank`, `bank-of-baroda`, `union-bank`, `yes-bank`, `income-tax`, `india-post`, `blue-dart`.

Each entry carries hand-chosen `keywords` (distinctive brand name tokens only; generic words such as `post`, `pay`, `live`, `office`, `yes`, `federal`, `bank` are omitted) and `upiTokens` (empty until M2). Every domain is a registrable domain under the bundled list. How each one was confirmed:
- **live**: the address was fetched and served the brand's own page, or redirected to it.
- **RBI list**: the Reserve Bank of India's [list of banks](https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx) links to it.
- **named on the brand's own page**: the brand's current site uses addresses under the old domain. The old domain itself blocked or did not answer the check.
- **Wikipedia infobox**: used where the brand's site blocks automated requests or shows no usable title.

Google Pay has no domain of its own, so `google.com` appears under both `google-pay` and `google`.

| Brand id | Domain | Confirmed by | Source |
|---|---|---|---|
| `sbi` | `sbi.co.in` | live | <https://sbi.co.in/> (redirects to sbi.bank.in) |
| `sbi` | `sbi.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `sbi` | `onlinesbi.sbi` | live | <https://onlinesbi.sbi/> (redirects to onlinesbi.sbi.bank.in) |
| `hdfc-bank` | `hdfcbank.com` | named on the brand's own page | <https://www.hdfc.bank.in/> |
| `hdfc-bank` | `hdfc.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `icici-bank` | `icicibank.com` | live | <https://icicibank.com/> (redirects to icici.bank.in) |
| `icici-bank` | `icici.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `axis-bank` | `axisbank.com` | live | <https://axisbank.com/> (redirects to axis.bank.in) |
| `axis-bank` | `axis.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `kotak` | `kotak.com` | live | <https://kotak.com/> (redirects to kotak.bank.in) |
| `kotak` | `kotak.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `pnb` | `pnbindia.in` | live | <https://pnbindia.in/> (redirects to pnb.bank.in) |
| `pnb` | `pnb.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `bank-of-baroda` | `bankofbaroda.in` | live | <https://bankofbaroda.in/> (redirects to bankofbaroda.bank.in) |
| `bank-of-baroda` | `bankofbaroda.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `canara-bank` | `canarabank.com` | live | <https://canarabank.com/> (redirects to canarabank.bank.in) |
| `canara-bank` | `canarabank.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `union-bank` | `unionbankofindia.co.in` | named on the brand's own page | <https://www.unionbankofindia.bank.in/en/home> |
| `union-bank` | `unionbankofindia.bank.in` | live | <https://www.unionbankofindia.bank.in/en/home> |
| `union-bank` | `unionbankonline.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `bank-of-india` | `bankofindia.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `indian-bank` | `indianbank.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `idbi-bank` | `idbibank.in` | live | <https://idbibank.in/> (redirects to idbi.bank.in) |
| `idbi-bank` | `idbi.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `yes-bank` | `yes.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `indusind-bank` | `indusind.com` | named on the brand's own page | <https://www.indusind.bank.in/> |
| `indusind-bank` | `indusind.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `idfc-first-bank` | `idfcfirstbank.com` | live | <https://idfcfirstbank.com/> (redirects to idfcfirst.bank.in) |
| `idfc-first-bank` | `idfcfirst.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `federal-bank` | `federalbank.co.in` | live | <https://federalbank.co.in/> (redirects to federal.bank.in) |
| `federal-bank` | `federal.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `rbl-bank` | `rblbank.com` | live | <https://rblbank.com/> (redirects to rbl.bank.in) |
| `rbl-bank` | `rbl.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `bandhan-bank` | `bandhanbank.com` | live | <https://bandhanbank.com/> (redirects to bandhan.bank.in) |
| `bandhan-bank` | `bandhan.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `uco-bank` | `ucobank.com` | live | <https://ucobank.com/> (redirects to uco.bank.in) |
| `uco-bank` | `uco.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `au-bank` | `aubank.in` | live | <https://aubank.in/> (redirects to au.bank.in) |
| `au-bank` | `au.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `central-bank-of-india` | `centralbank.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `indian-overseas-bank` | `iob.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `bank-of-maharashtra` | `bankofmaharashtra.bank.in` | RBI list | <https://www.rbi.org.in/commonman/english/scripts/banksinindia.aspx> |
| `rbi` | `rbi.org.in` | live | <https://rbi.org.in/> |
| `paytm` | `paytm.com` | live | <https://paytm.com/> |
| `phonepe` | `phonepe.com` | live | <https://www.phonepe.com/> |
| `google-pay` | `google.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Google_Pay_(payment_method)> |
| `bhim-npci` | `bhimupi.org.in` | live | <https://www.bhimupi.org.in/> |
| `bhim-npci` | `npci.org.in` | Wikipedia infobox | <https://en.wikipedia.org/wiki/National_Payments_Corporation_of_India> |
| `rupay` | `rupay.co.in` | Wikipedia infobox | <https://en.wikipedia.org/wiki/RuPay> |
| `cred` | `cred.club` | live | <https://cred.club/> |
| `mobikwik` | `mobikwik.com` | live | <https://www.mobikwik.com/> |
| `razorpay` | `razorpay.com` | live | <https://razorpay.com/> |
| `visa` | `visa.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Visa_Inc.> |
| `visa` | `visa.co.in` | live | <https://www.visa.co.in/> |
| `mastercard` | `mastercard.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Mastercard> |
| `paypal` | `paypal.com` | live | <https://www.paypal.com/> |
| `paypal` | `paypal.me` | live | <https://paypal.me/> (redirects to paypal.com) |
| `zerodha` | `zerodha.com` | live | <https://zerodha.com/> |
| `groww` | `groww.in` | live | <https://groww.in/> |
| `bse` | `bseindia.com` | live | <https://www.bseindia.com/> |
| `lic` | `licindia.in` | live | <https://licindia.in/> |
| `amazon` | `amazon.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Amazon_(company)> |
| `amazon` | `amazon.in` | live | <https://www.amazon.in/> (HTTP 503 robot page, titled "Amazon.in") |
| `flipkart` | `flipkart.com` | live | <https://www.flipkart.com/> |
| `myntra` | `myntra.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Myntra> |
| `meesho` | `meesho.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Meesho> |
| `nykaa` | `nykaa.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Nykaa> |
| `snapdeal` | `snapdeal.com` | live | <https://www.snapdeal.com/> |
| `bigbasket` | `bigbasket.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/BigBasket> |
| `swiggy` | `swiggy.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Swiggy> |
| `zomato` | `zomato.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Zomato> |
| `blinkit` | `blinkit.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Blinkit> |
| `uber` | `uber.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Uber> |
| `ola` | `olacabs.com` | live | <https://olacabs.com/> |
| `makemytrip` | `makemytrip.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/MakeMyTrip> |
| `india-post` | `indiapost.gov.in` | Wikipedia infobox | <https://en.wikipedia.org/wiki/India_Post> |
| `irctc` | `irctc.co.in` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Indian_Railway_Catering_and_Tourism_Corporation> |
| `income-tax` | `incometax.gov.in` | live | <https://www.incometax.gov.in/iec/foportal/> |
| `income-tax` | `incometaxindia.gov.in` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Income_Tax_Department> |
| `epfo` | `epfo.gov.in` | live | <https://www.epfo.gov.in/> |
| `epfo` | `epfindia.gov.in` | live | <https://epfindia.gov.in/> (redirects to epfo.gov.in) |
| `uidai-aadhaar` | `uidai.gov.in` | live | <https://uidai.gov.in/> |
| `digilocker` | `digilocker.gov.in` | live | <https://www.digilocker.gov.in/> |
| `passport-seva` | `passportindia.gov.in` | live | <https://www.passportindia.gov.in/psp> |
| `gst` | `gst.gov.in` | live | <https://www.gst.gov.in/> |
| `jio` | `jio.com` | live | <https://www.jio.com/> |
| `airtel` | `airtel.in` | live | <https://www.airtel.in/> |
| `vi` | `myvi.in` | live | <https://www.myvi.in/> |
| `bsnl` | `bsnl.co.in` | live | <https://bsnl.co.in/> |
| `whatsapp` | `whatsapp.com` | live | <https://www.whatsapp.com/> |
| `whatsapp` | `wa.me` | live | <https://wa.me/> (redirects to api.whatsapp.com) |
| `google` | `google.com` | live | <https://www.google.com/> |
| `google` | `google.co.in` | live | <https://google.co.in/> (redirects to google.com) |
| `google` | `gmail.com` | live | <https://gmail.com/> (redirects to Google sign-in for mail.google.com) |
| `google` | `g.co` | live | <https://g.co/> |
| `youtube` | `youtube.com` | live | <https://www.youtube.com/> |
| `youtube` | `youtu.be` | live | <https://youtu.be/> (redirects to youtube.com) |
| `microsoft` | `microsoft.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Microsoft> |
| `microsoft` | `office.com` | live | <https://office.com/> (redirects to m365.cloud.microsoft) |
| `microsoft` | `microsoft365.com` | live | <https://microsoft365.com/> (redirects to m365.cloud.microsoft) |
| `microsoft` | `live.com` | live | <https://login.live.com/> |
| `microsoft` | `microsoftonline.com` | live | <https://login.microsoftonline.com/> |
| `apple` | `apple.com` | live | <https://www.apple.com/> |
| `apple` | `icloud.com` | live | <https://www.icloud.com/> |
| `netflix` | `netflix.com` | live | <https://www.netflix.com/> |
| `facebook` | `facebook.com` | live | <https://www.facebook.com/> |
| `facebook` | `fb.com` | live | <https://fb.com/> (redirects to facebook.com) |
| `facebook` | `fb.me` | live | <https://fb.me/> (redirects to facebook.com) |
| `instagram` | `instagram.com` | live | <https://www.instagram.com/> |
| `linkedin` | `linkedin.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/LinkedIn> |
| `telegram` | `telegram.org` | live | <https://telegram.org/> |
| `telegram` | `telegram.me` | live | <https://telegram.me/> (redirects to telegram.org) |
| `telegram` | `t.me` | live | <https://t.me/> (redirects to telegram.org) |
| `x-twitter` | `x.com` | live | <https://x.com/> |
| `x-twitter` | `twitter.com` | live | <https://twitter.com/> (redirects to x.com) |
| `adobe` | `adobe.com` | Wikipedia infobox | <https://en.wikipedia.org/wiki/Adobe_Inc.> |
| `dropbox` | `dropbox.com` | live | <https://www.dropbox.com/> |
| `github` | `github.com` | live | <https://github.com/> |
| `spotify` | `spotify.com` | live | <https://spotify.com/> (redirects to open.spotify.com) |
| `jiohotstar` | `hotstar.com` | live | <https://www.hotstar.com/in> |
| `jiohotstar` | `jiohotstar.com` | live | <https://jiohotstar.com/> (redirects to hotstar.com) |
| `dhl` | `dhl.com` | live | <https://www.dhl.com/> |
| `fedex` | `fedex.com` | live | <https://www.fedex.com/> |
| `blue-dart` | `bluedart.com` | live | <https://www.bluedart.com/> |
| `delhivery` | `delhivery.com` | live | <https://www.delhivery.com/> |
| `dtdc` | `dtdc.com` | live | <https://www.dtdc.com/in/> |
| `dtdc` | `dtdc.in` | live | <https://dtdc.in/> (redirects to dtdc.com) |

## shorteners.txt
**Service page fetched.** The domain's own page, or the page it redirects to, describes a link shortener:
- `bit.ly`: <https://bit.ly/> (redirects to bitly.com)
- `tinyurl.com`: <https://tinyurl.com/>
- `t.co`: <https://t.co/>
- `v.gd`: <https://v.gd/>
- `is.gd`: <https://v.gd/faq.php> (sister service; is.gd itself blocks scripts)
- `cutt.ly`: <https://cutt.ly/>
- `tiny.cc`: <https://tiny.cc/>
- `rb.gy`: <https://free-url-shortener.rb.gy/>
- `da.gd`: <https://da.gd/>
- `ulvis.net`: <https://ulvis.net/>
- `s.id`: <https://s.id/>
- `clck.ru`: <https://clck.ru/>
- `u.to`: <https://u.to/>
- `tiny.one`: <https://tiny.one/> (redirects to tinyurl.com)
- `rotf.lol`: <https://rotf.lol/>
- `urlz.fr`: <https://urlz.fr/>
- `kutt.to`: <https://kutt.to/>
- `x.gd`: <https://x.gd/>
- `surl.li`: <https://surl.li/>
- `n9.cl`: <https://n9.cl/>
- `reurl.cc`: <https://reurl.cc/>
- `trib.al`: <https://trib.al/>
- `shorturl.gg`: <https://shorturl.gg/>
- `sor.bz`: <https://sor.bz/>
- `abre.ai`: <https://abre.ai/>
- `han.gl`: <https://han.gl/>
- `vo.la`: <https://vo.la/>
- `acesse.one`: <https://acesse.one/>
- `l1nq.com`: <https://l1nq.com/>
- `tr.ee`: <https://tr.ee/>
- `zpr.io`: <https://zpr.io/> (redirects to Zapier's URL Shortener page)
- `tinu.be`: <https://tinu.be/> (redirects to tinube.app)
- `snip.ly`: <https://snip.ly/> (redirects to sniply.io)
- `dub.sh`: <https://dub.co/help/article/default-dub-domains>

**Confirmed by another page.** The domain's own page was blocked or does not describe the service:
- `rebrand.ly`: <https://www.rebrandly.com/blog/is-rebrand-ly-safe>, the operator's own page
- `buff.ly`: redirects to buffer.com; described at <https://blog.short.io/built-in-url-shorteners/>
- `lnkd.in`: redirects to linkedin.com; described at <https://blog.short.io/built-in-url-shorteners/>
- `short.gy`: redirects to <https://short.io/>, a shortener service
- `t.ly` and `shorturl.at`: third-party only, <https://linklyhq.com/blog/best-link-shortener> and <https://github.com/738/awesome-url-shortener>. Both sites blocked the check.

## risky_tlds.txt
Cybercrime Information Center, "Phishing Domain Score" tables (phishing domains per 10,000 registered, top 20):
1. May to July 2026: <https://www.cybercrimeinfocenter.org/phishing-activity-in-tlds-may-july-2026>
2. May 2025 to April 2026: <https://www.cybercrimeinfocenter.org/phishing-activity-in-tlds-may-april-2026>

Order: the 20 TLDs of table 1 by score, then the 7 that appear only in table 2 by score. Scores from different periods are not comparable, so this is not one overall ranking. All 27 are in the bundled suffix list.

| TLD | Table | Score |
|---|---|---|
| `icu` | 1 | 835.2 |
| `cfd` | 1 | 813.8 |
| `garden` | 1 | 774.1 |
| `help` | 1 | 571.5 |
| `cam` | 1 | 481.1 |
| `mom` | 1 | 472.3 |
| `boats` | 1 | 458.2 |
| `vu` | 1 | 383.9 |
| `xin` | 1 | 361.5 |
| `cyou` | 1 | 301.6 |
| `lat` | 1 | 290.8 |
| `sbs` | 1 | 279.9 |
| `live` | 1 | 278.0 |
| `autos` | 1 | 262.3 |
| `ink` | 1 | 256.9 |
| `pro` | 1 | 245.6 |
| `homes` | 1 | 238.6 |
| `hair` | 1 | 233.6 |
| `finance` | 1 | 224.5 |
| `win` | 1 | 223.0 |
| `rest` | 2 | 981.0 |
| `mobi` | 2 | 845.1 |
| `qpon` | 2 | 819.8 |
| `best` | 2 | 706.6 |
| `top` | 2 | 596.1 |
| `wang` | 2 | 540.8 |
| `life` | 2 | 525.9 |

## lure_keywords.json
The sources below describe the lure themes. The exact word list, including every Hindi transliteration (`inaam`, `muft`, `turant`, `bijli`, `khata`, `yojana`, `paisa`, `jeeto`, `satyapan`, `labh` and the phrases built from them), was chosen by hand. It was not measured against a phishing data set.
- ICICI Bank, July 2026: LPG subsidy, urgent KYC, disconnection, OTP and APK lures. <https://www.icici.bank.in/campaigns/TOB/the-orange-book-vol-62/LPG-fraud>
- Business Today, 2026-06-10: "subsidy will be blocked", "update KYC". <https://www.businesstoday.in/amp/india/story/your-lpg-subsidy-will-be-blocked-why-this-message-should-set-off-alarm-bells-535803-2026-06-10>
- The Tribune, 2025-08-12: verify, login, account blocked or suspended, prize. <https://www.tribuneindia.com/news/exam-mentor/dont-take-the-bait-phishing-vishing-and-smishing-scams-on-the-rise/amp>
- PhonePe, 2020-08-21: cashback, rewards, claim. <https://www.phonepe.com/blog/trust-and-safety/stay-alert-from-cashback-frauds/>

Short words such as `free`, `offer`, `claim` and `otp` are common in honest links. Match whole words, not substrings. In the `upi` list, digits and punctuation end a word, and a space in a phrase also matches `_`, `-` or `.`. Bare `credit` and `loan` are left out of `upi` because they are common in honest payee names and notes (credit societies, loan EMIs).

## upi_handles.txt
**UNVERIFIED list.** NPCI's own list of apps and handles could not be read: <https://www.npci.org.in/what-we-do/upi/3rd-party-apps> redirects to <https://www.npci.org.in/product/upi/all-members>, which returned no table. The entries come from these pages instead, so the list is incomplete and a missing handle is not evidence of fraud:
- 36 handles from the BHIM site's "UPI Apps live on IPO" table (undated): <https://www.bhimupi.org.in/upi-live-ipo>. Some entries may be retired. `@BARODAMPAY` is stored in lower case.
- `okaxis`, `okhdfcbank`, `okicici`, `oksbi`, also on Google Pay Help: <https://support.google.com/pay/india/answer/10331134?hl=en>
- `ybl`, `ibl`, `axl`, also on PhonePe's site: <https://www.phonepe.com/press/phonepe-partners-with-icici-bank-on-upi-multi-bank/> and <https://www.phonepe.com/press/phonepe-partners-with-axis-bank-on-upi-multi-bank/>
- `ptyes`, `ptaxis`, `pthdfc`, `ptsbi`, on Paytm's site: <https://paytm.com/support/investor-relations/paytm-services-update-2026>

## Unverified, excluded
**Brand domains**
- `bankofindia.co.in`, `yesbank.in`: old bank domains. Wikidata lists them as former sites, but neither could be confirmed on a primary source.
- `indianbank.in`, `iob.in`, `centralbankofindia.co.in`, `bankofmaharashtra.in`, `southindianbank.com`: old bank domains that returned an empty page, an error or no answer.
- `netpnb.com`: did not resolve.
- `irctc.com`, `parivahan.gov.in`, `outlook.com`: connection, certificate or HTTP errors, and no other source checked.
- `ajio.com`, `bookmyshow.com`: sites block automated requests, and no Wikipedia infobox was found.
- `nseindia.com`, `mca.gov.in`, `tatamotors.com`: blocked or failed the check, and no infobox confirmation was obtained.

**Shorteners**
- `ow.ly`: reported as closed to new links, though old ones still redirect (<https://linklyhq.com/blog/best-link-shortener>).
- `git.io`: its page says it accepts no new links.
- `goo.gl`, `0rz.tw`, `shorte.st`, `smarturl.it`: returned 404 or 410.
- `adf.ly`, `bl.ink`, `hyperurl.co`: redirect to a different product.
- `encr.pw`: page says the domain may be for sale. `shortest.link`: now a news page. `gg.gg`, `snipurl.com`: placeholder or maintenance page.
- `shrtco.de`, `1url.com`, `chilp.it`, `tny.im`, `urlday.cc`: page does not show a working service.
- `bitly.ws`, `short.link`, `qrco.de`, `soo.gd`, `0x0.st`, `amzn.to`: no usable answer.
- `kutt.it`: listed as a former domain of Kutt. `shorter.me`, `t2m.io`, `ln.run`, `ouo.io`, `urlr.me`, `qr.ae`: blocked the check.
- `lstu.fr`: reserved to its owner. `oe.cd`: shortens OECD links only.
- `t.me`, `wa.me`, `youtu.be`, `fb.me`, `g.co`: brand links, listed under the brand instead.

**UPI handles**
- `waicici`, `waaxis`, `wahdfcbank`, `wasbi` (WhatsApp) and `apl`, `yapl`, `rapl` (Amazon Pay): seen only in a search engine's extract of the NPCI page.
