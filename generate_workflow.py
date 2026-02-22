"""
Generate SAOCEDS Workflow Diagram for Thesis/Presentation
Author: Md. Mehedi Hasan (20CSE016)
University of Barisal - January 2026
"""

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch, Circle
import numpy as np

def generate_workflow_diagram():
    """Generate SAOCEDS 6-Phase Workflow Diagram."""
    
    # Create figure with appropriate size
    fig, ax = plt.subplots(figsize=(14, 16))
    ax.set_xlim(0, 14)
    ax.set_ylim(0, 18)
    ax.axis('off')
    
    # Title
    ax.text(7, 17.5, 'SAOCEDS: System Workflow', fontsize=20, fontweight='bold', 
            ha='center', va='center', color='#1a1a2e')
    ax.text(7, 16.9, 'Self-Adapting Online Clustering for Evolving Data Streams', 
            fontsize=12, ha='center', va='center', style='italic', color='#666666')
    
    # Colors for each phase
    colors = {
        'input': '#3498db',
        'phase1': '#9b59b6',
        'phase2': '#e74c3c',
        'phase3': '#f39c12',
        'phase4': '#1abc9c',
        'phase5': '#2ecc71',
        'phase6': '#34495e'
    }
    
    # Box dimensions
    box_width = 11
    box_height = 1.8
    x_center = 7
    arrow_color = '#2c3e50'
    
    # ==================== INPUT BOX ====================
    y_input = 15.8
    input_box = FancyBboxPatch((x_center - box_width/2, y_input - 0.5), box_width, 1.0,
                                boxstyle="round,pad=0.05,rounding_size=0.2",
                                facecolor=colors['input'], edgecolor='#2980b9', linewidth=2)
    ax.add_patch(input_box)
    ax.text(x_center, y_input, 'DATA STREAM INPUT', fontsize=12, fontweight='bold',
            ha='center', va='center', color='white')
    ax.text(x_center, y_input - 0.25, 'KDDCUP.csv - 41 Features, ~494,000 Records', 
            fontsize=9, ha='center', va='center', color='white')
    
    # Arrow
    ax.annotate('', xy=(x_center, 14.9), xytext=(x_center, 15.25),
                arrowprops=dict(arrowstyle='->', color=arrow_color, lw=2))
    
    # ==================== PHASE 1 ====================
    y1 = 13.8
    phase1_box = FancyBboxPatch((x_center - box_width/2, y1 - box_height/2), box_width, box_height,
                                 boxstyle="round,pad=0.05,rounding_size=0.2",
                                 facecolor=colors['phase1'], edgecolor='#8e44ad', linewidth=2)
    ax.add_patch(phase1_box)
    ax.text(x_center, y1 + 0.5, 'PHASE 1: Data Preprocessing & Auto-Tuning', 
            fontsize=11, fontweight='bold', ha='center', va='center', color='white')
    ax.text(x_center, y1, 'Min-Max Normalization: X\' = (X - Xmin) / (Xmax - Xmin)', 
            fontsize=9, ha='center', va='center', color='white', family='monospace')
    ax.text(x_center, y1 - 0.5, 'k-NN Parameter Estimation (k=5) | Warmup: 100 samples', 
            fontsize=9, ha='center', va='center', color='white')
    
    # Phase label
    ax.add_patch(Circle((1.2, y1), 0.4, facecolor=colors['phase1'], edgecolor='white', linewidth=2))
    ax.text(1.2, y1, '1', fontsize=14, fontweight='bold', ha='center', va='center', color='white')
    
    # Arrow
    ax.annotate('', xy=(x_center, 12.5), xytext=(x_center, 12.85),
                arrowprops=dict(arrowstyle='->', color=arrow_color, lw=2))
    
    # ==================== PHASE 2 ====================
    y2 = 11.4
    phase2_box = FancyBboxPatch((x_center - box_width/2, y2 - box_height/2), box_width, box_height,
                                 boxstyle="round,pad=0.05,rounding_size=0.2",
                                 facecolor=colors['phase2'], edgecolor='#c0392b', linewidth=2)
    ax.add_patch(phase2_box)
    ax.text(x_center, y2 + 0.5, 'PHASE 2: ADWIN Concept Drift Detection', 
            fontsize=11, fontweight='bold', ha='center', va='center', color='white')
    ax.text(x_center, y2, 'Hoeffding Bound: e = sqrt(ln(2/d) / 2n)', 
            fontsize=9, ha='center', va='center', color='white', family='monospace')
    ax.text(x_center, y2 - 0.5, 'Drift Detected -> Fade = Fade x 0.8 | d = 0.002', 
            fontsize=9, ha='center', va='center', color='white')
    
    ax.add_patch(Circle((1.2, y2), 0.4, facecolor=colors['phase2'], edgecolor='white', linewidth=2))
    ax.text(1.2, y2, '2', fontsize=14, fontweight='bold', ha='center', va='center', color='white')
    
    # Arrow
    ax.annotate('', xy=(x_center, 10.1), xytext=(x_center, 10.45),
                arrowprops=dict(arrowstyle='->', color=arrow_color, lw=2))
    
    # ==================== PHASE 3 ====================
    y3 = 9.0
    phase3_box = FancyBboxPatch((x_center - box_width/2, y3 - box_height/2), box_width, box_height,
                                 boxstyle="round,pad=0.05,rounding_size=0.2",
                                 facecolor=colors['phase3'], edgecolor='#d68910', linewidth=2)
    ax.add_patch(phase3_box)
    ax.text(x_center, y3 + 0.5, 'PHASE 3: Micro-Cluster Assignment', 
            fontsize=11, fontweight='bold', ha='center', va='center', color='white')
    ax.text(x_center, y3, 'Distance: d^2 = Sum(xi - ci)^2', 
            fontsize=9, ha='center', va='center', color='white', family='monospace')
    ax.text(x_center, y3 - 0.5, 'Hoeffding-Adjusted Radius: r_eff = r + e_hoeffding', 
            fontsize=9, ha='center', va='center', color='white')
    
    ax.add_patch(Circle((1.2, y3), 0.4, facecolor=colors['phase3'], edgecolor='white', linewidth=2))
    ax.text(1.2, y3, '3', fontsize=14, fontweight='bold', ha='center', va='center', color='white')
    
    # Arrow
    ax.annotate('', xy=(x_center, 7.7), xytext=(x_center, 8.05),
                arrowprops=dict(arrowstyle='->', color=arrow_color, lw=2))
    
    # ==================== PHASE 4 ====================
    y4 = 6.6
    phase4_box = FancyBboxPatch((x_center - box_width/2, y4 - box_height/2), box_width, box_height,
                                 boxstyle="round,pad=0.05,rounding_size=0.2",
                                 facecolor=colors['phase4'], edgecolor='#16a085', linewidth=2)
    ax.add_patch(phase4_box)
    ax.text(x_center, y4 + 0.5, 'PHASE 4: Cluster Maintenance', 
            fontsize=11, fontweight='bold', ha='center', va='center', color='white')
    ax.text(x_center, y4, 'EMA: mu_new = (1-a)*mu_old + a*x_new  |  a = 0.01', 
            fontsize=9, ha='center', va='center', color='white', family='monospace')
    ax.text(x_center, y4 - 0.5, 'Reservoir Sampling (k=10) | Life Decay & Cleanup', 
            fontsize=9, ha='center', va='center', color='white')
    
    ax.add_patch(Circle((1.2, y4), 0.4, facecolor=colors['phase4'], edgecolor='white', linewidth=2))
    ax.text(1.2, y4, '4', fontsize=14, fontweight='bold', ha='center', va='center', color='white')
    
    # Arrow
    ax.annotate('', xy=(x_center, 5.3), xytext=(x_center, 5.65),
                arrowprops=dict(arrowstyle='->', color=arrow_color, lw=2))
    
    # ==================== PHASE 5 ====================
    y5 = 4.2
    phase5_box = FancyBboxPatch((x_center - box_width/2, y5 - box_height/2), box_width, box_height,
                                 boxstyle="round,pad=0.05,rounding_size=0.2",
                                 facecolor=colors['phase5'], edgecolor='#27ae60', linewidth=2)
    ax.add_patch(phase5_box)
    ax.text(x_center, y5 + 0.5, 'PHASE 5: DBSTREAM Macro-Clustering', 
            fontsize=11, fontweight='bold', ha='center', va='center', color='white')
    ax.text(x_center, y5, 'Shared Density: d_overlap = 0.7 x (ri + rj)', 
            fontsize=9, ha='center', va='center', color='white', family='monospace')
    ax.text(x_center, y5 - 0.5, 'Graph-based Label Propagation | BFS Connected Components', 
            fontsize=9, ha='center', va='center', color='white')
    
    ax.add_patch(Circle((1.2, y5), 0.4, facecolor=colors['phase5'], edgecolor='white', linewidth=2))
    ax.text(1.2, y5, '5', fontsize=14, fontweight='bold', ha='center', va='center', color='white')
    
    # Arrow
    ax.annotate('', xy=(x_center, 2.9), xytext=(x_center, 3.25),
                arrowprops=dict(arrowstyle='->', color=arrow_color, lw=2))
    
    # ==================== PHASE 6 ====================
    y6 = 1.8
    phase6_box = FancyBboxPatch((x_center - box_width/2, y6 - box_height/2), box_width, box_height,
                                 boxstyle="round,pad=0.05,rounding_size=0.2",
                                 facecolor=colors['phase6'], edgecolor='#2c3e50', linewidth=2)
    ax.add_patch(phase6_box)
    ax.text(x_center, y6 + 0.5, 'PHASE 6: Output & Evaluation', 
            fontsize=11, fontweight='bold', ha='center', va='center', color='white')
    ax.text(x_center, y6, 'Output: [SampleID, MicroClusterID, MacroClusterID, GroundTruth]', 
            fontsize=9, ha='center', va='center', color='white', family='monospace')
    ax.text(x_center, y6 - 0.5, 'Metrics: Purity, F-Measure, Jaccard, Rand Index', 
            fontsize=9, ha='center', va='center', color='white')
    
    ax.add_patch(Circle((1.2, y6), 0.4, facecolor=colors['phase6'], edgecolor='white', linewidth=2))
    ax.text(1.2, y6, '6', fontsize=14, fontweight='bold', ha='center', va='center', color='white')
    
    # ==================== FEEDBACK LOOP ====================
    # Draw feedback arrow on the right side
    ax.annotate('', xy=(12.8, 13.8), xytext=(12.8, 4.2),
                arrowprops=dict(arrowstyle='->', color='#7f8c8d', lw=2, 
                               connectionstyle='arc3,rad=0'))
    ax.text(13.2, 9, 'Online\nRefinement\n(Every 10K)', fontsize=8, ha='left', va='center', 
            color='#7f8c8d', style='italic')
    
    # Footer
    ax.text(7, 0.3, 'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
            fontsize=9, ha='center', va='center', style='italic', color='#888888')
    
    plt.tight_layout()
    
    # Save images
    plt.savefig('SAOCEDS_Workflow.png', dpi=300, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: SAOCEDS_Workflow.png (300 DPI)")
    
    plt.savefig('SAOCEDS_Workflow_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: SAOCEDS_Workflow_PPT.png (150 DPI - PowerPoint)")
    
    plt.savefig('SAOCEDS_Workflow.pdf', bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: SAOCEDS_Workflow.pdf")
    
    plt.close()
    
    # ==================== HORIZONTAL VERSION (16:9) ====================
    fig2, ax2 = plt.subplots(figsize=(16, 9))
    ax2.set_xlim(0, 16)
    ax2.set_ylim(0, 9)
    ax2.axis('off')
    
    # Title
    ax2.text(8, 8.5, 'SAOCEDS: 6-Phase Processing Pipeline', fontsize=18, fontweight='bold', 
             ha='center', va='center', color='#1a1a2e')
    
    # Horizontal boxes
    box_w = 2.2
    box_h = 5.5
    y_base = 1.5
    start_x = 0.8
    gap = 0.3
    
    phases = [
        ('Phase 1', 'Preprocessing\n& Auto-Tuning', 'Min-Max\nk-NN (k=5)', colors['phase1']),
        ('Phase 2', 'ADWIN Drift\nDetection', 'Hoeffding\nBound', colors['phase2']),
        ('Phase 3', 'Micro-Cluster\nAssignment', 'Adjusted\nRadius', colors['phase3']),
        ('Phase 4', 'Cluster\nMaintenance', 'EMA +\nReservoir', colors['phase4']),
        ('Phase 5', 'DBSTREAM\nMacro-Cluster', 'Shared\nDensity', colors['phase5']),
        ('Phase 6', 'Output &\nEvaluation', 'Metrics\nOutput', colors['phase6']),
    ]
    
    for i, (phase, title, desc, color) in enumerate(phases):
        x = start_x + i * (box_w + gap)
        
        # Main box
        box = FancyBboxPatch((x, y_base), box_w, box_h,
                             boxstyle="round,pad=0.05,rounding_size=0.15",
                             facecolor=color, edgecolor='white', linewidth=2)
        ax2.add_patch(box)
        
        # Phase number
        ax2.add_patch(Circle((x + box_w/2, y_base + box_h - 0.6), 0.35, 
                            facecolor='white', edgecolor=color, linewidth=2))
        ax2.text(x + box_w/2, y_base + box_h - 0.6, str(i+1), fontsize=12, 
                fontweight='bold', ha='center', va='center', color=color)
        
        # Title
        ax2.text(x + box_w/2, y_base + box_h - 1.4, phase, fontsize=10, 
                fontweight='bold', ha='center', va='center', color='white')
        
        # Description
        ax2.text(x + box_w/2, y_base + box_h/2, title, fontsize=10, 
                ha='center', va='center', color='white', fontweight='bold')
        
        # Sub-description
        ax2.text(x + box_w/2, y_base + 0.8, desc, fontsize=8, 
                ha='center', va='center', color='white', style='italic')
        
        # Arrow between boxes
        if i < 5:
            ax2.annotate('', xy=(x + box_w + gap - 0.1, y_base + box_h/2), 
                        xytext=(x + box_w + 0.1, y_base + box_h/2),
                        arrowprops=dict(arrowstyle='->', color='#2c3e50', lw=2))
    
    # Input arrow
    ax2.annotate('', xy=(start_x - 0.1, y_base + box_h/2), 
                xytext=(start_x - 0.6, y_base + box_h/2),
                arrowprops=dict(arrowstyle='->', color='#3498db', lw=3))
    ax2.text(start_x - 0.9, y_base + box_h/2, 'Data\nStream', fontsize=9, 
            ha='right', va='center', fontweight='bold', color='#3498db')
    
    # Output arrow
    end_x = start_x + 5 * (box_w + gap) + box_w
    ax2.annotate('', xy=(end_x + 0.6, y_base + box_h/2), 
                xytext=(end_x + 0.1, y_base + box_h/2),
                arrowprops=dict(arrowstyle='->', color='#34495e', lw=3))
    ax2.text(end_x + 0.7, y_base + box_h/2, 'Cluster\nLabels', fontsize=9, 
            ha='left', va='center', fontweight='bold', color='#34495e')
    
    # Footer
    ax2.text(8, 0.3, 'SAOCEDS - Self-Adapting Online Clustering for Evolving Data Streams | Md. Mehedi Hasan',
            fontsize=9, ha='center', va='center', style='italic', color='#888888')
    
    plt.tight_layout()
    
    plt.savefig('SAOCEDS_Workflow_Horizontal.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("Saved: SAOCEDS_Workflow_Horizontal.png (16:9 - PowerPoint)")
    
    plt.close()
    
    print("\n" + "="*60)
    print("All workflow diagrams generated successfully!")
    print("="*60)
    print("\nFiles created:")
    print("  1. SAOCEDS_Workflow.png        - Vertical (300 DPI, Thesis)")
    print("  2. SAOCEDS_Workflow_PPT.png    - Vertical (150 DPI, PPT)")
    print("  3. SAOCEDS_Workflow.pdf        - Vertical (Vector)")
    print("  4. SAOCEDS_Workflow_Horizontal.png - Horizontal (16:9, PPT)")

if __name__ == "__main__":
    generate_workflow_diagram()
