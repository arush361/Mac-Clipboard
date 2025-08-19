#!/usr/bin/env python3
"""
DMG Background Image Creator
Creates a beautiful background image for the DMG installer
"""

import os
import sys

def create_background_with_pil(output_path):
    """Create background using PIL/Pillow"""
    try:
        from PIL import Image, ImageDraw, ImageFont
        
        width, height = 520, 320
        
        # Create gradient background
        image = Image.new('RGB', (width, height))
        draw = ImageDraw.Draw(image)
        
        # Create a subtle radial gradient
        center_x, center_y = width // 2, height // 2
        max_radius = ((width/2)**2 + (height/2)**2)**0.5
        
        for y in range(height):
            for x in range(width):
                # Calculate distance from center
                distance = ((x - center_x)**2 + (y - center_y)**2)**0.5
                ratio = distance / max_radius
                
                # Create gradient from light blue to white
                r = int(245 + ratio * 10)  # 245-255
                g = int(248 + ratio * 7)   # 248-255
                b = int(255)               # Pure white to light blue
                
                r = min(255, max(0, r))
                g = min(255, max(0, g))
                b = min(255, max(0, b))
                
                image.putpixel((x, y), (r, g, b))
        
        # Add branding text
        try:
            # Try to use a nice font
            font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 24)
        except:
            font = ImageFont.load_default()
        
        # Main title
        title = "Clipboard History"
        bbox = draw.textbbox((0, 0), title, font=font)
        text_width = bbox[2] - bbox[0]
        x = (width - text_width) // 2
        y = 50
        draw.text((x, y), title, fill='#333333', font=font)
        
        # Subtitle
        try:
            subtitle_font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 16)
        except:
            subtitle_font = ImageFont.load_default()
        
        subtitle = "Drag to Applications folder to install"
        bbox = draw.textbbox((0, 0), subtitle, font=subtitle_font)
        text_width = bbox[2] - bbox[0]
        x = (width - text_width) // 2
        y = height - 50
        draw.text((x, y), subtitle, fill='#666666', font=subtitle_font)
        
        # Add some visual elements (arrows or guides)
        # Draw a subtle arrow from app to Applications
        arrow_y = 200
        draw.line([(180, arrow_y), (340, arrow_y)], fill='#999999', width=2)
        # Arrow head
        draw.polygon([(335, arrow_y-5), (340, arrow_y), (335, arrow_y+5)], fill='#999999')
        
        image.save(output_path, 'PNG')
        return True
        
    except ImportError:
        return False

def create_background_simple(output_path):
    """Create a simple background using basic tools"""
    # Create a simple SVG that can be converted
    svg_content = '''<?xml version="1.0" encoding="UTF-8"?>
<svg width="520" height="320" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="bg" cx="50%" cy="50%" r="70%">
      <stop offset="0%" style="stop-color:#ffffff;stop-opacity:1" />
      <stop offset="100%" style="stop-color:#f0f8ff;stop-opacity:1" />
    </radialGradient>
  </defs>
  <rect width="520" height="320" fill="url(#bg)"/>
  <text x="260" y="70" font-family="Helvetica, Arial, sans-serif" font-size="24" 
        text-anchor="middle" fill="#333333">Clipboard History</text>
  <text x="260" y="270" font-family="Helvetica, Arial, sans-serif" font-size="16" 
        text-anchor="middle" fill="#666666">Drag to Applications folder to install</text>
  <line x1="180" y1="200" x2="340" y2="200" stroke="#999999" stroke-width="2"/>
  <polygon points="335,195 340,200 335,205" fill="#999999"/>
</svg>'''
    
    # Save SVG temporarily
    svg_path = output_path.replace('.png', '.svg')
    with open(svg_path, 'w') as f:
        f.write(svg_content)
    
    # Try to convert with various tools
    conversion_commands = [
        f'rsvg-convert -w 520 -h 320 -o "{output_path}" "{svg_path}"',
        f'convert "{svg_path}" "{output_path}"',
        f'sips -s format png "{svg_path}" --out "{output_path}"'
    ]
    
    for cmd in conversion_commands:
        if os.system(cmd + ' 2>/dev/null') == 0:
            os.remove(svg_path)
            return True
    
    # If all else fails, just copy the SVG
    os.rename(svg_path, output_path.replace('.png', '.svg'))
    return False

def main():
    if len(sys.argv) != 2:
        print("Usage: python3 create_dmg_background.py <output_path>")
        sys.exit(1)
    
    output_path = sys.argv[1]
    
    # Ensure output directory exists
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    
    # Try PIL first, then fallback to simple method
    if create_background_with_pil(output_path):
        print(f"✅ Created background image with PIL: {output_path}")
    elif create_background_simple(output_path):
        print(f"✅ Created background image: {output_path}")
    else:
        print(f"❌ Failed to create background image")
        sys.exit(1)

if __name__ == "__main__":
    main()
