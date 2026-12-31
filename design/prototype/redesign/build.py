#!/usr/bin/env python3
"""Build the redesigns from ../index.html plus src/. Run: python3 build.py"""
import re
from pathlib import Path
here = Path(__file__).parent; src = here / 'src'
base = (here.parent / 'index.html').read_text(encoding='utf-8')
STYLES = {  # file: (title, Google Fonts query)
    'minimalist': ('Minimalist', 'Schibsted+Grotesk:wght@400;500;600'),
    'apple': ('Apple HIG', None),
    'luxury': ('Luxury', 'Bodoni+Moda:ital,opsz,wght@0,6..96,400;0,6..96,500;1,6..96,400&family=Hanken+Grotesk:wght@400;500;600'),
    'glass': ('Glassmorphism', 'Manrope:wght@400;500;600;700'),
    # Variants "<parent>-<name>" stack their own CSS and JS on top of the parent style
    'apple-maps': ('Apple HIG, Maps', None),
    'apple-widgets': ('Apple HIG, Widgets', None),
    'apple-today': ('Apple HIG, Today', None),
    'luxury-hotel': ('Luxury, Grand Hotel', 'Marcellus&family=Jost:wght@400;500;600'),
    'luxury-lookbook': ('Luxury, Lookbook', 'Tenor+Sans&family=Instrument+Sans:wght@400;500;600'),
    'luxury-watch': ('Luxury, Timepiece', 'Forum&family=Albert+Sans:wght@400;500;600'),
    'glass-deck': ('Glassmorphism, Deck', 'Urbanist:wght@500;600;700'),
    'glass-sky': ('Glassmorphism, Sky', 'Figtree:wght@400;500;600;700'),
    'glass-control': ('Glassmorphism, Control', 'Geist:wght@400;500;600'),
    'gradient': ('Gradient', 'Bricolage+Grotesque:opsz,wght@12..96,500;12..96,700&family=Onest:wght@400;500;600'),
    'social': ('Social Minimalism', 'Figtree:wght@400;500;600;700'),
}
INIT = 'renderFeed(); renderExplore(); syncEvents(); renderMessages();'
END = "showAuth('welcome');\n})();"
def sub(s, old, new):
    assert s.count(old) == 1, f'{s.count(old)} matches for {old[:50]!r}'
    return s.replace(old, new)
read = lambda n: (src / n).read_text(encoding='utf-8')
for key, (name, fonts) in STYLES.items():
    layers = [key.split('-')[0], key] if '-' in key else [key]
    css = '\n'.join(read(k + '.css') for k in layers)
    js = '  {\n' + '  {\n'.join(read(k + '.js') for k in layers) + '  }\n' * len(layers)
    h = re.sub(r'<title>.*?</title>', f'<title>Neighbourly: {name}</title>', base, count=1)
    link = f'<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>\n<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family={fonts}&display=swap">\n' if fonts else ''
    h = sub(h, '</head>', f'{link}<style>\n{read("shared.css")}\n{css}</style>\n</head>')
    h = sub(h, INIT, read('shared.js') + js + '  ' + INIT)
    h = sub(h, END, "showAuth('welcome');\n" + read('preview.js') + '})();')
    (here / f'{key}.html').write_text(h, encoding='utf-8')
    print('built', key)
