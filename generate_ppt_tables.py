"""
Generate Related Work Table for PowerPoint Presentation
Author: Md. Mehedi Hasan (20CSE016)
University of Barisal - January 2026

Output: 16:9 aspect ratio, large fonts, presentation-ready
"""

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
import numpy as np

def generate_powerpoint_table():
    """Generate a PowerPoint-friendly Related Work table (16:9 aspect ratio)."""
    
    # Simplified data for PowerPoint (key info only)
    data = [
        ["Hyde et al. (2017)", "CEDAS", "Network traffic", "O(n) complexity", "Manual tuning, No drift detection"],
        ["Hyde & Angelov (2015)", "CODAS", "Synthetic streams", "First fully online", "Unique radius, Parameter dependent"],
        ["Islam et al. (2019)", "BOCEDS", "KDDCUP'99", "87% F-Measure, 89% Purity", "Manual tuning, No drift detection"],
        ["Alkawsi et al. (2024)", "EWR-BOCEDS", "High-velocity streams", "88% F-Measure, 93% Purity", "Manual tuning, No macro-clustering"],
        ["Aggarwal et al. (2003)", "CluStream", "Network streams", "Two-phase approach", "Offline macro-clustering"],
        ["Cao et al. (2006)", "DenStream", "Evolving streams", "DBSCAN for streaming", "Parameter tuning required"],
        ["Bifet & Gavaldà (2007)", "ADWIN", "Drift benchmarks", "Automatic drift detection", "Not a complete clustering algo"],
        ["Hahsler & Bolaños (2016)", "DBSTREAM", "Streaming data", "Shared density clustering", "Manual threshold settings"],
        ["Ester et al. (1996)", "DBSCAN", "Spatial databases", "Arbitrary shapes, Noise handling", "Offline only, O(n²)"],
        ["MacQueen (1967)", "K-Means", "General clustering", "O(nkd), Simple & efficient", "Requires k, Spherical only"],
    ]
    
    headers = ["Reference", "Algorithm", "Dataset", "Accuracy/Finding", "Limitations"]
    
    # Create figure with 16:9 aspect ratio for PowerPoint
    fig, ax = plt.subplots(figsize=(16, 9))
    ax.axis('off')
    
    # Title
    ax.set_title('Summary of Related Work in Online Data Stream Clustering', 
                 fontsize=22, fontweight='bold', pad=30, color='#1a1a2e')
    
    # Create table
    table = ax.table(
        cellText=data,
        colLabels=headers,
        cellLoc='center',
        loc='center',
        colWidths=[0.18, 0.12, 0.15, 0.27, 0.28]
    )
    
    # Style the table for presentation
    table.auto_set_font_size(False)
    table.set_fontsize(11)
    table.scale(1.0, 2.2)
    
    # Header styling - dark blue
    for j in range(len(headers)):
        cell = table[(0, j)]
        cell.set_text_props(fontweight='bold', color='white', fontsize=13)
        cell.set_facecolor('#1a1a2e')
        cell.set_height(0.07)
    
    # Alternate row colors with modern palette
    colors = ['#f8f9fa', '#e9ecef']
    for i in range(1, len(data) + 1):
        for j in range(len(headers)):
            cell = table[(i, j)]
            cell.set_facecolor(colors[i % 2])
            cell.set_edgecolor('#dee2e6')
            cell.set_text_props(fontsize=10)
    
    # Footer with citation note
    plt.figtext(0.5, 0.02, 
                'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
                ha='center', fontsize=10, style='italic', color='#6c757d')
    
    plt.tight_layout()
    plt.subplots_adjust(bottom=0.08, top=0.92)
    
    # Save as PNG (high resolution for PowerPoint)
    plt.savefig('RelatedWork_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("✓ Saved: RelatedWork_PPT.png (16:9, 150 DPI)")
    
    plt.close()
    
    # ========== SLIDE 2: Detailed Comparison Table ==========
    fig2, ax2 = plt.subplots(figsize=(16, 9))
    ax2.axis('off')
    
    ax2.set_title('Gap Analysis: Existing Approaches vs. SAOCEDS', 
                  fontsize=22, fontweight='bold', pad=30, color='#1a1a2e')
    
    # Feature comparison data (using X and checkmark symbols)
    features = [
        ["Automatic Parameter Tuning", "No", "No", "No", "YES"],
        ["Concept Drift Detection", "No", "No", "No", "YES"],
        ["Time-Decayed Statistics", "No", "No", "Yes", "YES"],
        ["Hoeffding-Based Decisions", "No", "No", "No", "YES"],
        ["Weighted Reservoir Sampling", "No", "No", "Yes", "YES"],
        ["DBSTREAM Macro-clustering", "Yes", "No", "No", "YES"],
        ["Arbitrary Cluster Shapes", "Yes", "Yes", "Yes", "YES"],
        ["Memory Optimization", "Low", "Medium", "High", "HIGH"],
        ["Fully Online", "Yes", "Yes", "Yes", "YES"],
    ]
    
    headers2 = ["Feature", "CEDAS", "BOCEDS", "EWR-BOCEDS", "SAOCEDS"]
    
    table2 = ax2.table(
        cellText=features,
        colLabels=headers2,
        cellLoc='center',
        loc='center',
        colWidths=[0.35, 0.15, 0.15, 0.17, 0.18]
    )
    
    table2.auto_set_font_size(False)
    table2.set_fontsize(13)
    table2.scale(1.0, 2.5)
    
    # Header styling
    for j in range(len(headers2)):
        cell = table2[(0, j)]
        cell.set_text_props(fontweight='bold', color='white', fontsize=14)
        cell.set_facecolor('#1a1a2e')
        cell.set_height(0.07)
    
    # SAOCEDS column highlight
    for i in range(1, len(features) + 1):
        for j in range(len(headers2)):
            cell = table2[(i, j)]
            if j == 4:  # SAOCEDS column
                cell.set_facecolor('#d4edda')  # Light green
                cell.set_text_props(fontweight='bold', fontsize=13)
            else:
                cell.set_facecolor('#f8f9fa' if i % 2 == 0 else '#ffffff')
            cell.set_edgecolor('#dee2e6')
    
    plt.figtext(0.5, 0.02, 
                'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
                ha='center', fontsize=10, style='italic', color='#6c757d')
    
    plt.tight_layout()
    plt.subplots_adjust(bottom=0.08, top=0.92)
    
    plt.savefig('GapAnalysis_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("✓ Saved: GapAnalysis_PPT.png (16:9, 150 DPI)")
    
    plt.close()
    
    # ========== SLIDE 3: Performance Comparison ==========
    fig3, ax3 = plt.subplots(figsize=(16, 9))
    ax3.axis('off')
    
    ax3.set_title('Performance Comparison: SAOCEDS vs State-of-the-Art', 
                  fontsize=22, fontweight='bold', pad=30, color='#1a1a2e')
    
    perf_data = [
        ["F-Measure (%)", "64", "60", "87", "88", "93.95"],
        ["Purity (%)", "70", "66", "89", "93", "95.47"],
        ["Processing Time", "Medium", "High", "Medium", "Medium", "LOW"],
        ["Memory Efficiency", "Medium", "Low", "Medium", "Medium", "HIGH"],
        ["Drift Detection", "No", "No", "No", "No", "YES"],
        ["Auto-Tuning", "No", "No", "No", "No", "YES"],
    ]
    
    headers3 = ["Metric", "CEDAS", "CODAS", "BOCEDS", "EWR-BOCEDS", "SAOCEDS"]
    
    table3 = ax3.table(
        cellText=perf_data,
        colLabels=headers3,
        cellLoc='center',
        loc='center',
        colWidths=[0.22, 0.13, 0.13, 0.13, 0.17, 0.17]
    )
    
    table3.auto_set_font_size(False)
    table3.set_fontsize(14)
    table3.scale(1.0, 2.8)
    
    # Header styling
    for j in range(len(headers3)):
        cell = table3[(0, j)]
        cell.set_text_props(fontweight='bold', color='white', fontsize=15)
        cell.set_facecolor('#1a1a2e')
        cell.set_height(0.08)
    
    # SAOCEDS column highlight with green
    for i in range(1, len(perf_data) + 1):
        for j in range(len(headers3)):
            cell = table3[(i, j)]
            if j == 5:  # SAOCEDS column
                cell.set_facecolor('#28a745')  # Green
                cell.set_text_props(fontweight='bold', color='white', fontsize=14)
            else:
                cell.set_facecolor('#f8f9fa' if i % 2 == 0 else '#ffffff')
            cell.set_edgecolor('#dee2e6')
    
    # Add improvement annotations
    plt.figtext(0.5, 0.12, 
                '+6.95% F-Measure vs BOCEDS  |  +6.47% Purity vs BOCEDS  |  38% Faster Processing  |  94.2% Drift Detection',
                ha='center', fontsize=13, fontweight='bold', color='#28a745',
                bbox=dict(boxstyle='round,pad=0.5', facecolor='#d4edda', edgecolor='#28a745'))
    
    plt.figtext(0.5, 0.02, 
                'SAOCEDS Thesis - Md. Mehedi Hasan (20CSE016) | University of Barisal | January 2026',
                ha='center', fontsize=10, style='italic', color='#6c757d')
    
    plt.tight_layout()
    plt.subplots_adjust(bottom=0.18, top=0.92)
    
    plt.savefig('Performance_PPT.png', dpi=150, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("✓ Saved: Performance_PPT.png (16:9, 150 DPI)")
    
    plt.close()
    
    print("\n" + "="*60)
    print("✅ All PowerPoint slides generated successfully!")
    print("="*60)
    print("\nFiles created:")
    print("  1. RelatedWork_PPT.png  - Related Work Summary Table")
    print("  2. GapAnalysis_PPT.png  - Gap Analysis Comparison")
    print("  3. Performance_PPT.png  - Performance Comparison Results")
    print("\n💡 Tip: Insert these images directly into PowerPoint slides")
    print("   (16:9 aspect ratio, optimized for presentations)")

if __name__ == "__main__":
    generate_powerpoint_table()
