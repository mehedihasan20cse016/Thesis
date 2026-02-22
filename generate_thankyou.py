"""
Generate Creative Thank You Slide for PowerPoint
Author: Md. Mehedi Hasan (20CSE016)
University of Barisal - January 2026
"""

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, Circle, Wedge, Rectangle
import numpy as np

def generate_thank_you_slides():
    """Generate creative Thank You slides for PowerPoint (16:9)."""
    
    # ==================== STYLE 1: Gradient with Icons ====================
    fig1, ax1 = plt.subplots(figsize=(16, 9))
    ax1.set_xlim(0, 16)
    ax1.set_ylim(0, 9)
    ax1.axis('off')
    
    # Background gradient effect using rectangles
    for i in range(100):
        alpha = 0.02
        color = plt.cm.Blues(0.3 + i * 0.005)
        rect = Rectangle((0, i * 0.09), 16, 0.1, facecolor=color, alpha=0.5)
        ax1.add_patch(rect)
    
    # Main Thank You text
    ax1.text(8, 5.5, 'Thank You!', fontsize=60, fontweight='bold', 
             ha='center', va='center', color='#1a1a2e',
             fontfamily='sans-serif')
    
    # Subtitle
    ax1.text(8, 4.3, 'Questions & Discussion', fontsize=24, 
             ha='center', va='center', color='#34495e', style='italic')
    
    # Decorative line
    ax1.plot([4, 12], [3.7, 3.7], color='#3498db', linewidth=3)
    
    # Presenter info box
    info_box = FancyBboxPatch((4.5, 1.2), 7, 2.2,
                               boxstyle="round,pad=0.05,rounding_size=0.2",
                               facecolor='#1a1a2e', edgecolor='#3498db', 
                               linewidth=3, alpha=0.9)
    ax1.add_patch(info_box)
    
    ax1.text(8, 2.9, 'Md. Mehedi Hasan', fontsize=18, fontweight='bold',
             ha='center', va='center', color='white')
    ax1.text(8, 2.4, 'ID: 20CSE016', fontsize=14,
             ha='center', va='center', color='#3498db')
    ax1.text(8, 1.9, 'Supervisor: Dr. Md Manjur Ahmed', fontsize=12,
             ha='center', va='center', color='#aaaaaa')
    ax1.text(8, 1.5, 'Department of CSE | University of Barisal | January 2026', fontsize=10,
             ha='center', va='center', color='#888888')
    
    # Decorative circles
    for i, (x, y, r, c) in enumerate([
        (1.5, 7.5, 0.8, '#3498db'), (14.5, 7.5, 0.6, '#9b59b6'),
        (2, 1.5, 0.5, '#e74c3c'), (14, 1, 0.7, '#2ecc71'),
        (0.8, 4, 0.4, '#f39c12'), (15.2, 5, 0.5, '#1abc9c'),
    ]):
        circle = Circle((x, y), r, facecolor=c, alpha=0.3)
        ax1.add_patch(circle)
    
    plt.tight_layout()
    plt.savefig('ThankYou_Style1.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: ThankYou_Style1.png (Gradient Style)")
    plt.close()
    
    # ==================== STYLE 2: Minimalist Dark ====================
    fig2, ax2 = plt.subplots(figsize=(16, 9))
    ax2.set_xlim(0, 16)
    ax2.set_ylim(0, 9)
    ax2.axis('off')
    ax2.set_facecolor('#1a1a2e')
    fig2.patch.set_facecolor('#1a1a2e')
    
    # Large Thank You
    ax2.text(8, 5.5, 'THANK YOU', fontsize=70, fontweight='bold', 
             ha='center', va='center', color='white',
             fontfamily='sans-serif')
    
    # Accent line
    ax2.plot([5, 11], [4.5, 4.5], color='#3498db', linewidth=4)
    
    # Question prompt
    ax2.text(8, 3.8, 'Any Questions?', fontsize=28, 
             ha='center', va='center', color='#3498db')
    
    # Presenter info
    ax2.text(8, 2.2, 'Md. Mehedi Hasan  |  20CSE016', fontsize=16,
             ha='center', va='center', color='#cccccc')
    ax2.text(8, 1.6, 'Supervisor: Dr. Md Manjur Ahmed', fontsize=14,
             ha='center', va='center', color='#888888')
    ax2.text(8, 1.0, 'University of Barisal  |  January 2026', fontsize=12,
             ha='center', va='center', color='#666666')
    
    # Corner accents
    ax2.plot([0, 2], [9, 9], color='#3498db', linewidth=8)
    ax2.plot([0, 0], [9, 7], color='#3498db', linewidth=8)
    ax2.plot([14, 16], [0, 0], color='#3498db', linewidth=8)
    ax2.plot([16, 16], [0, 2], color='#3498db', linewidth=8)
    
    plt.tight_layout()
    plt.savefig('ThankYou_Style2_Dark.png', dpi=150, bbox_inches='tight', 
                facecolor='#1a1a2e', edgecolor='none')
    print("Saved: ThankYou_Style2_Dark.png (Minimalist Dark)")
    plt.close()
    
    # ==================== STYLE 3: Colorful Academic ====================
    fig3, ax3 = plt.subplots(figsize=(16, 9))
    ax3.set_xlim(0, 16)
    ax3.set_ylim(0, 9)
    ax3.axis('off')
    
    # Colorful top banner
    colors_banner = ['#3498db', '#9b59b6', '#e74c3c', '#f39c12', '#2ecc71', '#1abc9c']
    for i, color in enumerate(colors_banner):
        rect = Rectangle((i * 16/6, 8.3), 16/6 + 0.1, 0.7, facecolor=color)
        ax3.add_patch(rect)
    
    # Main content area
    content_box = FancyBboxPatch((1, 1), 14, 6.8,
                                  boxstyle="round,pad=0.02,rounding_size=0.15",
                                  facecolor='#f8f9fa', edgecolor='#dee2e6', linewidth=2)
    ax3.add_patch(content_box)
    
    # Thank You text with shadow effect
    ax3.text(8.05, 5.75, 'Thank You!', fontsize=55, fontweight='bold', 
             ha='center', va='center', color='#cccccc')  # Shadow
    ax3.text(8, 5.8, 'Thank You!', fontsize=55, fontweight='bold', 
             ha='center', va='center', color='#2c3e50')
    
    # Questions
    ax3.text(8, 4.5, 'Questions & Discussion Welcome', fontsize=20, 
             ha='center', va='center', color='#7f8c8d', style='italic')
    
    # Divider
    ax3.plot([3, 13], [3.8, 3.8], color='#3498db', linewidth=2, linestyle='--')
    
    # Info cards
    cards_info = [
        ('Presenter', 'Md. Mehedi Hasan\n20CSE016', '#3498db'),
        ('Supervisor', 'Dr. Md Manjur Ahmed', '#9b59b6'),
        ('Institution', 'University of Barisal\nDept. of CSE', '#2ecc71'),
    ]
    
    card_width = 3.8
    start_x = 2
    gap = 0.5
    
    for i, (label, value, color) in enumerate(cards_info):
        x = start_x + i * (card_width + gap)
        
        # Card
        card = FancyBboxPatch((x, 1.5), card_width, 2,
                              boxstyle="round,pad=0.02,rounding_size=0.1",
                              facecolor='white', edgecolor=color, linewidth=2)
        ax3.add_patch(card)
        
        # Label header
        header = FancyBboxPatch((x, 3.1), card_width, 0.4,
                                boxstyle="round,pad=0.01,rounding_size=0.05",
                                facecolor=color, edgecolor=color)
        ax3.add_patch(header)
        ax3.text(x + card_width/2, 3.3, label, fontsize=10, fontweight='bold',
                ha='center', va='center', color='white')
        
        # Value
        ax3.text(x + card_width/2, 2.3, value, fontsize=10,
                ha='center', va='center', color='#2c3e50')
    
    # Date badge
    date_badge = FancyBboxPatch((12.5, 0.3), 2.5, 0.6,
                                 boxstyle="round,pad=0.02,rounding_size=0.1",
                                 facecolor='#f39c12', edgecolor='#d68910', linewidth=2)
    ax3.add_patch(date_badge)
    ax3.text(13.75, 0.6, 'January 2026', fontsize=10, fontweight='bold',
            ha='center', va='center', color='white')
    
    plt.tight_layout()
    plt.savefig('ThankYou_Style3_Academic.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: ThankYou_Style3_Academic.png (Colorful Academic)")
    plt.close()
    
    # ==================== STYLE 4: Professional with SAOCEDS Branding ====================
    fig4, ax4 = plt.subplots(figsize=(16, 9))
    ax4.set_xlim(0, 16)
    ax4.set_ylim(0, 9)
    ax4.axis('off')
    
    # Background with subtle pattern
    ax4.set_facecolor('#f5f7fa')
    fig4.patch.set_facecolor('#f5f7fa')
    
    # Left accent bar
    left_bar = Rectangle((0, 0), 0.4, 9, facecolor='#2ecc71')
    ax4.add_patch(left_bar)
    
    # SAOCEDS logo/badge
    logo_circle = Circle((2.5, 7), 1.2, facecolor='#2ecc71', edgecolor='white', linewidth=3)
    ax4.add_patch(logo_circle)
    ax4.text(2.5, 7, 'S', fontsize=40, fontweight='bold',
            ha='center', va='center', color='white')
    
    ax4.text(4.2, 7.3, 'SAOCEDS', fontsize=18, fontweight='bold',
            ha='left', va='center', color='#2c3e50')
    ax4.text(4.2, 6.7, 'Self-Adapting Online Clustering', fontsize=10,
            ha='left', va='center', color='#7f8c8d')
    
    # Main Thank You
    ax4.text(8, 4.8, 'Thank You!', fontsize=65, fontweight='bold', 
             ha='center', va='center', color='#2c3e50')
    
    ax4.text(8, 3.6, 'for your attention', fontsize=22, 
             ha='center', va='center', color='#95a5a6', style='italic')
    
    # Contact/Info section
    info_bg = FancyBboxPatch((3, 0.8), 10, 2,
                              boxstyle="round,pad=0.02,rounding_size=0.1",
                              facecolor='white', edgecolor='#e0e0e0', linewidth=1)
    ax4.add_patch(info_bg)
    
    ax4.text(8, 2.3, 'Md. Mehedi Hasan', fontsize=16, fontweight='bold',
            ha='center', va='center', color='#2c3e50')
    ax4.text(8, 1.8, 'ID: 20CSE016  |  Supervisor: Dr. Md Manjur Ahmed', fontsize=11,
            ha='center', va='center', color='#7f8c8d')
    ax4.text(8, 1.3, 'Department of Computer Science & Engineering', fontsize=10,
            ha='center', va='center', color='#95a5a6')
    ax4.text(8, 0.95, 'University of Barisal  |  January 2026', fontsize=10,
            ha='center', va='center', color='#95a5a6')
    
    # Question mark decoration
    ax4.text(14, 5, '?', fontsize=100, fontweight='bold',
            ha='center', va='center', color='#ecf0f1', alpha=0.5)
    
    plt.tight_layout()
    plt.savefig('ThankYou_Style4_Professional.png', dpi=150, bbox_inches='tight', 
                facecolor='#f5f7fa', edgecolor='none')
    print("Saved: ThankYou_Style4_Professional.png (SAOCEDS Branding)")
    plt.close()
    
    # ==================== STYLE 5: Modern Geometric ====================
    fig5, ax5 = plt.subplots(figsize=(16, 9))
    ax5.set_xlim(0, 16)
    ax5.set_ylim(0, 9)
    ax5.axis('off')
    
    # Geometric shapes background
    shapes = [
        (Circle((1, 8), 1.5, facecolor='#3498db', alpha=0.2)),
        (Circle((15, 1), 2, facecolor='#e74c3c', alpha=0.2)),
        (Circle((14, 8), 1, facecolor='#f39c12', alpha=0.3)),
        (Circle((2, 2), 1.2, facecolor='#9b59b6', alpha=0.2)),
        (Wedge((0, 4.5), 3, 270, 360, facecolor='#2ecc71', alpha=0.15)),
        (Wedge((16, 4.5), 3, 90, 180, facecolor='#1abc9c', alpha=0.15)),
    ]
    for shape in shapes:
        ax5.add_patch(shape)
    
    # Hexagon-like pattern (simplified with circles)
    for x in np.arange(0, 17, 2):
        for y in np.arange(0, 10, 2):
            c = Circle((x, y), 0.08, facecolor='#bdc3c7', alpha=0.3)
            ax5.add_patch(c)
    
    # Main content
    ax5.text(8, 5.5, 'THANK YOU', fontsize=60, fontweight='bold', 
             ha='center', va='center', color='#2c3e50', 
             fontfamily='sans-serif')
    
    # Underline accent
    ax5.fill([5, 5.5, 11, 10.5], [4.5, 4.3, 4.3, 4.5], color='#3498db')
    
    ax5.text(8, 3.5, 'Questions?', fontsize=30, 
             ha='center', va='center', color='#3498db')
    
    # Footer info
    ax5.text(8, 1.8, 'Md. Mehedi Hasan  (20CSE016)', fontsize=14, fontweight='bold',
            ha='center', va='center', color='#2c3e50')
    ax5.text(8, 1.2, 'Supervisor: Dr. Md Manjur Ahmed  |  University of Barisal', fontsize=11,
            ha='center', va='center', color='#7f8c8d')
    ax5.text(8, 0.7, 'Bachelor Thesis Defense  |  January 2026', fontsize=10,
            ha='center', va='center', color='#95a5a6')
    
    plt.tight_layout()
    plt.savefig('ThankYou_Style5_Geometric.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: ThankYou_Style5_Geometric.png (Modern Geometric)")
    plt.close()
    
    print("\n" + "="*60)
    print("All Thank You slides generated successfully!")
    print("="*60)
    print("\nFiles created:")
    print("  1. ThankYou_Style1.png        - Gradient with decorations")
    print("  2. ThankYou_Style2_Dark.png   - Minimalist dark theme")
    print("  3. ThankYou_Style3_Academic.png - Colorful academic style")
    print("  4. ThankYou_Style4_Professional.png - SAOCEDS branding")
    print("  5. ThankYou_Style5_Geometric.png - Modern geometric")

if __name__ == "__main__":
    generate_thank_you_slides()
