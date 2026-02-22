"""
Generate Related Work References Image for PowerPoint
Author: Md. Mehedi Hasan (20CSE016)
University of Barisal - January 2026
"""

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch

def generate_references_slide():
    """Generate References slide for PowerPoint (16:9)."""
    
    # Create figure with 16:9 aspect ratio
    fig, ax = plt.subplots(figsize=(16, 9))
    ax.set_xlim(0, 16)
    ax.set_ylim(0, 9)
    ax.axis('off')
    
    # Title
    ax.text(8, 8.5, 'References', fontsize=24, fontweight='bold', 
            ha='center', va='center', color='#1a1a2e')
    
    # References data
    references = [
        ("[1]", "Hyde, R. & Angelov, P. (2017)", 
         "CEDAS: Clustering of Evolving Data Streams into Arbitrary Shapes.", 
         "IEEE International Joint Conference on Neural Networks (IJCNN)."),
        
        ("[2]", "Hyde, R. & Angelov, P. (2015)", 
         "CODAS: Clustering Online Data in Arbitrary Shapes.", 
         "IEEE International Conference on Intelligent Systems."),
        
        ("[3]", "Islam, M. et al. (2019)", 
         "BOCEDS: Buffer-based Online Clustering for Evolving Data Streams.", 
         "Journal of King Saud University - Computer and Information Sciences."),
        
        ("[4]", "Alkawsi, G. et al. (2024)", 
         "EWR-BOCEDS: Entropy Window Reduction Buffer-based Online Clustering.", 
         "Applied Soft Computing."),
        
        ("[5]", "Aggarwal, C. et al. (2003)", 
         "A Framework for Clustering Evolving Data Streams.", 
         "Proceedings of the 29th VLDB Conference."),
        
        ("[6]", "Cao, F. et al. (2006)", 
         "Density-Based Clustering over an Evolving Data Stream with Noise.", 
         "SIAM International Conference on Data Mining (SDM)."),
        
        ("[7]", "Bifet, A. & Gavaldà, R. (2007)", 
         "Learning from Time-Changing Data with Adaptive Windowing.", 
         "SIAM International Conference on Data Mining (SDM)."),
        
        ("[8]", "Hahsler, M. & Bolaños, M. (2016)", 
         "Clustering Data Streams Based on Shared Density.", 
         "IEEE Transactions on Knowledge and Data Engineering (TKDE)."),
        
        ("[9]", "Ester, M. et al. (1996)", 
         "A Density-Based Algorithm for Discovering Clusters in Large Spatial Databases.", 
         "Proceedings of the 2nd KDD Conference."),
        
        ("[10]", "MacQueen, J. (1967)", 
         "Some Methods for Classification and Analysis of Multivariate Observations.", 
         "5th Berkeley Symposium on Mathematical Statistics and Probability."),
    ]
    
    # Draw references
    y_start = 7.8
    y_step = 0.72
    
    for i, (num, authors, title, venue) in enumerate(references):
        y = y_start - i * y_step
        
        # Reference number
        ax.text(0.5, y, num, fontsize=10, fontweight='bold', 
                ha='left', va='top', color='#2980b9')
        
        # Authors
        ax.text(1.1, y, authors, fontsize=9, fontweight='bold', 
                ha='left', va='top', color='#1a1a2e')
        
        # Title
        ax.text(1.1, y - 0.25, title, fontsize=9, 
                ha='left', va='top', color='#333333', style='italic')
        
        # Venue
        ax.text(1.1, y - 0.5, venue, fontsize=8, 
                ha='left', va='top', color='#666666')
    
    # Footer
    ax.text(8, 0.3, 'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
            fontsize=9, ha='center', va='center', style='italic', color='#888888')
    
    plt.tight_layout()
    
    plt.savefig('References_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: References_PPT.png (16:9, 150 DPI)")
    
    plt.close()
    
    # ==================== SLIDE 2: Two-Column Layout ====================
    fig2, ax2 = plt.subplots(figsize=(16, 9))
    ax2.set_xlim(0, 16)
    ax2.set_ylim(0, 9)
    ax2.axis('off')
    
    # Title
    ax2.text(8, 8.5, 'References', fontsize=24, fontweight='bold', 
             ha='center', va='center', color='#1a1a2e')
    
    # Left column - Stream Clustering Algorithms
    ax2.text(0.5, 7.8, 'Stream Clustering Algorithms', fontsize=12, fontweight='bold', 
             ha='left', va='top', color='#2980b9')
    
    left_refs = [
        ("[1] Hyde & Angelov (2017)", "CEDAS - Arbitrary-shaped cluster formation"),
        ("[2] Hyde & Angelov (2015)", "CODAS - First fully online approach"),
        ("[3] Islam et al. (2019)", "BOCEDS - Buffer-based mechanism"),
        ("[4] Alkawsi et al. (2024)", "EWR-BOCEDS - Reservoir sampling"),
        ("[5] Aggarwal et al. (2003)", "CluStream - Micro-cluster summaries"),
        ("[6] Cao et al. (2006)", "DenStream - Density streaming"),
    ]
    
    y = 7.3
    for ref, desc in left_refs:
        ax2.text(0.5, y, ref, fontsize=10, fontweight='bold', 
                ha='left', va='top', color='#1a1a2e')
        ax2.text(0.5, y - 0.3, desc, fontsize=9, 
                ha='left', va='top', color='#555555')
        y -= 0.9
    
    # Right column - Foundation Algorithms
    ax2.text(8.5, 7.8, 'Foundation & Techniques', fontsize=12, fontweight='bold', 
             ha='left', va='top', color='#27ae60')
    
    right_refs = [
        ("[7] Bifet & Gavaldà (2007)", "ADWIN - Adaptive windowing for drift"),
        ("[8] Hahsler & Bolaños (2016)", "DBSTREAM - Shared density clustering"),
        ("[9] Ester et al. (1996)", "DBSCAN - Density-based clustering"),
        ("[10] MacQueen (1967)", "K-Means - Partitioning method"),
        ("[11] Hoeffding (1963)", "Hoeffding Bound - Statistical confidence"),
        ("[12] Vitter (1985)", "Reservoir Sampling - Random sampling"),
    ]
    
    y = 7.3
    for ref, desc in right_refs:
        ax2.text(8.5, y, ref, fontsize=10, fontweight='bold', 
                ha='left', va='top', color='#1a1a2e')
        ax2.text(8.5, y - 0.3, desc, fontsize=9, 
                ha='left', va='top', color='#555555')
        y -= 0.9
    
    # Divider line
    ax2.plot([8, 8], [1, 7.8], color='#cccccc', linewidth=1, linestyle='--')
    
    # Footer
    ax2.text(8, 0.3, 'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
            fontsize=9, ha='center', va='center', style='italic', color='#888888')
    
    plt.tight_layout()
    
    plt.savefig('References_TwoColumn_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: References_TwoColumn_PPT.png (16:9, Two-Column)")
    
    plt.close()
    
    # ==================== SLIDE 3: Visual Cards Style ====================
    fig3, ax3 = plt.subplots(figsize=(16, 9))
    ax3.set_xlim(0, 16)
    ax3.set_ylim(0, 9)
    ax3.axis('off')
    
    # Title
    ax3.text(8, 8.6, 'Key References', fontsize=22, fontweight='bold', 
             ha='center', va='center', color='#1a1a2e')
    
    # Reference cards
    cards = [
        ("[1] CEDAS", "Hyde et al., 2017", "Arbitrary-shaped clusters\nGraph-based macro-clustering", '#9b59b6'),
        ("[2] CODAS", "Hyde et al., 2015", "First fully online\nArbitrary shapes", '#3498db'),
        ("[3] BOCEDS", "Islam et al., 2019", "Buffer mechanism\n87% F-Measure", '#e74c3c'),
        ("[4] EWR-BOCEDS", "Alkawsi et al., 2024", "Reservoir sampling\n88% F-Measure", '#f39c12'),
        ("[5] CluStream", "Aggarwal et al., 2003", "Micro-clusters\nTwo-phase approach", '#1abc9c'),
        ("[6] DenStream", "Cao et al., 2006", "Density streaming\nFading function", '#2ecc71'),
        ("[7] ADWIN", "Bifet et al., 2007", "Drift detection\nHoeffding bound", '#e67e22'),
        ("[8] DBSTREAM", "Hahsler et al., 2016", "Shared density\nLabel propagation", '#34495e'),
    ]
    
    # 4x2 grid
    card_w = 3.5
    card_h = 2.8
    start_x = 0.5
    start_y = 5.2
    gap_x = 0.4
    gap_y = 0.5
    
    for i, (title, author, desc, color) in enumerate(cards):
        row = i // 4
        col = i % 4
        
        x = start_x + col * (card_w + gap_x)
        y = start_y - row * (card_h + gap_y)
        
        # Card background
        card = FancyBboxPatch((x, y), card_w, card_h,
                              boxstyle="round,pad=0.02,rounding_size=0.1",
                              facecolor=color, edgecolor='white', linewidth=2, alpha=0.9)
        ax3.add_patch(card)
        
        # Title
        ax3.text(x + card_w/2, y + card_h - 0.4, title, fontsize=11, fontweight='bold',
                ha='center', va='center', color='white')
        
        # Author
        ax3.text(x + card_w/2, y + card_h - 0.85, author, fontsize=9,
                ha='center', va='center', color='white', style='italic')
        
        # Description
        ax3.text(x + card_w/2, y + card_h/2 - 0.3, desc, fontsize=9,
                ha='center', va='center', color='white')
    
    # Footer
    ax3.text(8, 0.3, 'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
            fontsize=9, ha='center', va='center', style='italic', color='#888888')
    
    plt.tight_layout()
    
    plt.savefig('References_Cards_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: References_Cards_PPT.png (16:9, Visual Cards)")
    
    plt.close()
    
    print("\n" + "="*60)
    print("All reference slides generated successfully!")
    print("="*60)
    print("\nFiles created:")
    print("  1. References_PPT.png         - Full references list")
    print("  2. References_TwoColumn_PPT.png - Two-column layout")
    print("  3. References_Cards_PPT.png   - Visual cards style")

if __name__ == "__main__":
    generate_references_slide()
