"""
Generate Related Work Table Image for SAOCEDS Thesis
Author: Md. Mehedi Hasan (20CSE016)
University of Barisal - January 2026
"""

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.table import Table
import numpy as np

def generate_related_work_table():
    """Generate a professional Related Work comparison table as an image."""
    
    # Table data with proper citations
    data = [
        ["Hyde et al. (2017) [1]", "Network traffic,\nSensor data", "CEDAS", 
         "O(n) complexity;\nArbitrary-shaped clusters", 
         "Manual tuning required;\nNo drift detection"],
        
        ["Hyde & Angelov\n(2015) [2]", "Synthetic &\nreal-world streams", "CODAS", 
         "First fully online\narbitrary-shape clustering", 
         "Unique radius for all;\nNon-homogeneous issues"],
        
        ["Islam et al.\n(2019) [3]", "KDDCUP'99", "BOCEDS", 
         "87% F-Measure;\n89% Purity", 
         "Manual tuning;\nNo drift detection"],
        
        ["Alkawsi et al.\n(2024) [4]", "High-velocity\nstreams", "EWR-BOCEDS", 
         "88% F-Measure;\n93% Purity", 
         "Manual tuning;\nNo macro-clustering"],
        
        ["Hyde (2017) [5]", "Various streaming\ndatasets", "i-CODAS", 
         "Improved noise handling;\nOptimized processing", 
         "Manual configuration;\nLimited adaptability"],
        
        ["Aggarwal et al.\n(2003) [6]", "Network streams,\nE-commerce", "CluStream", 
         "Two-phase approach;\nMicro-cluster summaries", 
         "Offline macro-clustering;\nSpherical assumption"],
        
        ["Cao et al.\n(2006) [7]", "Synthetic evolving\nstreams", "DenStream", 
         "DBSCAN for streaming;\nFading function", 
         "Parameter tuning;\nHigh-dim limitations"],
        
        ["Bifet & Gavaldà\n(2007) [8]", "Drift benchmarks", "ADWIN", 
         "Automatic drift detection;\nHoeffding bounds", 
         "Not a clustering algo;\nNeeds integration"],
        
        ["Hahsler & Bolaños\n(2016) [9]", "Various streaming\ndata", "DBSTREAM", 
         "Shared density;\nGraph-based clustering", 
         "Manual thresholds;\nDense stream cost"],
        
        ["Ester et al.\n(1996) [10]", "Spatial databases", "DBSCAN", 
         "Arbitrary shapes;\nNoise handling", 
         "Offline only;\nO(n²) complexity"],
        
        ["MacQueen\n(1967) [11]", "General clustering", "K-Means", 
         "O(nkd) complexity;\nSimple & efficient", 
         "Requires k; Spherical;\nNot for streaming"],
    ]
    
    # Column headers
    headers = ["Reference", "Dataset", "Algorithm", "Accuracy/Finding", "Limitations/Challenges"]
    
    # Create figure with appropriate size
    fig, ax = plt.subplots(figsize=(16, 14))
    ax.axis('off')
    ax.set_title('Table: Summary of Related Work in Online Data Stream Clustering\n', 
                 fontsize=14, fontweight='bold', pad=20)
    
    # Create table
    table = ax.table(
        cellText=data,
        colLabels=headers,
        cellLoc='left',
        loc='center',
        colWidths=[0.14, 0.12, 0.12, 0.30, 0.32]
    )
    
    # Style the table
    table.auto_set_font_size(False)
    table.set_fontsize(8)
    table.scale(1.2, 2.0)
    
    # Style header row
    for j, header in enumerate(headers):
        cell = table[(0, j)]
        cell.set_text_props(fontweight='bold', color='white')
        cell.set_facecolor('#2E4057')
        cell.set_height(0.06)
    
    # Alternate row colors
    for i in range(1, len(data) + 1):
        for j in range(len(headers)):
            cell = table[(i, j)]
            if i % 2 == 0:
                cell.set_facecolor('#E8F4F8')
            else:
                cell.set_facecolor('#FFFFFF')
            cell.set_edgecolor('#CCCCCC')
    
    # Add references section
    references = """
References:
[1] Hyde, R. & Angelov, P. (2017). CEDAS: Clustering of Evolving Data Streams into Arbitrary Shapes.
[2] Hyde, R. & Angelov, P. (2015). CODAS: Clustering Online Data in Arbitrary Shapes.
[3] Islam, M. et al. (2019). BOCEDS: Buffer-based Online Clustering for Evolving Data Streams.
[4] Alkawsi, G. et al. (2024). EWR-BOCEDS: Entropy Window Reduction BOCEDS.
[5] Hyde, R. (2017). i-CODAS: Improved CODAS. PhD Thesis.
[6] Aggarwal, C. et al. (2003). A Framework for Clustering Evolving Data Streams. VLDB.
[7] Cao, F. et al. (2006). Density-Based Clustering over an Evolving Data Stream. SDM.
[8] Bifet, A. & Gavaldà, R. (2007). Learning from Time-Changing Data with Adaptive Windowing. SDM.
[9] Hahsler, M. & Bolaños, M. (2016). Clustering Data Streams Based on Shared Density. IEEE TKDE.
[10] Ester, M. et al. (1996). A Density-Based Algorithm for Discovering Clusters. KDD.
[11] MacQueen, J. (1967). Some Methods for Classification and Analysis of Multivariate Observations.
"""
    
    plt.figtext(0.5, 0.02, references, ha='center', fontsize=7, 
                family='monospace', wrap=True,
                bbox=dict(boxstyle='round', facecolor='#F5F5F5', edgecolor='#CCCCCC'))
    
    plt.tight_layout()
    plt.subplots_adjust(bottom=0.22)
    
    # Save as PNG (high resolution)
    plt.savefig('RelatedWork_Table.png', dpi=300, bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("✓ Saved: RelatedWork_Table.png (300 DPI)")
    
    # Save as PDF
    plt.savefig('RelatedWork_Table.pdf', bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("✓ Saved: RelatedWork_Table.pdf")
    
    # Save as SVG (vector format)
    plt.savefig('RelatedWork_Table.svg', bbox_inches='tight', 
                facecolor='white', edgecolor='none')
    print("✓ Saved: RelatedWork_Table.svg")
    
    plt.show()
    print("\n✅ All table images generated successfully!")

if __name__ == "__main__":
    generate_related_work_table()
