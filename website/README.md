# Alongside Website

A modern, professional single-page website showcasing the Alongside AI Teammates platform.

## Overview

This website presents the Alongside concept with a clean, tech-forward design that emphasizes:
- Human-in-the-loop AI collaboration
- Enterprise-grade security and compliance
- Artifact-centric workflow management
- Modern microservices architecture

## Features

- **Responsive Design**: Works seamlessly on desktop, tablet, and mobile devices
- **Modern UI/UX**: Clean aesthetics with gradient accents and smooth animations
- **Interactive Elements**: Smooth scrolling, hover effects, and form interactions
- **Semantic Structure**: Accessible HTML5 with proper heading hierarchy and ARIA labels
- **Performance Optimized**: Minimal dependencies, fast load times

## Structure

```
website/
├── index.html      # Main landing page
├── styles.css      # Comprehensive styling
├── script.js       # Interactive functionality
└── README.md       # This file
```

## Quick Start

### Option 1: Direct File Access (Development)

Simply open `index.html` in your web browser:
```bash
# On macOS/Linux
open index.html

# Or right-click and select "Open with" your browser
```

### Option 2: Local Server (Recommended)

For a better development experience with proper MIME types:

```bash
# Using Python 3
python3 -m http.server 8000

# Using Python 2
python -m SimpleHTTPServer 8000

# Using Node.js (if you have http-server installed)
npx http-server -p 8000

# Using PHP
php -S localhost:8000
```

Then visit: http://localhost:8000

### Option 3: Docker (Production-Ready)

```bash
# Build the image
docker build -t alongside-website .

# Run the container
docker run -p 80:80 alongside-website
```

## Customization

### Colors

Edit the CSS variables in `styles.css`:

```css
:root {
    --primary: #0ea5e9;
    --primary-dark: #0284c7;
    --background: #0f172a;
    /* ... more variables */
}
```

### Content Updates

All content is in `index.html`:
- Hero section text and visuals
- Feature descriptions
- Architecture diagram
- Use cases
- Call-to-action forms

## Browser Support

- Chrome (latest)
- Firefox (latest)
- Safari (latest)
- Edge (latest)
- Mobile browsers (iOS Safari, Chrome Mobile)

## Performance

- **No External Dependencies**: All styles and scripts are self-contained
- **Optimized CSS**: Efficient selectors and minimal file size (~15KB)
- **Minimal JavaScript**: Only essential interactive features
- **No External Fonts**: Uses system fonts for fastest loading

## Accessibility

- Semantic HTML5 elements
- Proper heading hierarchy (h1 → h2 → h3)
- ARIA labels for interactive elements
- Keyboard navigation support
- Focus indicators for screen readers

## Future Enhancements

Potential improvements:
- Blog/news section
- Pricing page
- Case studies showcase
- Interactive demo
- Dark mode toggle
- Internationalization (i18n)

## License

This website is part of the Alongside project and follows the same licensing terms.

## Contact

For questions or feedback about the website, please refer to the main project documentation.