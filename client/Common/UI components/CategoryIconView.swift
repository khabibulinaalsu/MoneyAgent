import UIKit

final class CategoryIconView: UIView {
    private let size: CGFloat
    
    private let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    init(size: CGFloat) {
        self.size = size
        super.init(frame: .zero)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with category: CategoryUIModel) {
        imageView.image = UIImage(systemName: category.iconName) ?? .categoryFallback
        imageView.tintColor = category.color
        backgroundColor = category.color.withAlphaComponent(0.15)
    }
    
    
    func reset() {
        imageView.image = nil
        imageView.tintColor = nil
        backgroundColor = .clear
    }
    
    private func setupUI() {
        layer.cornerRadius = size * 0.3
        addSubview(imageView)
        
        translatesAutoresizingMaskIntoConstraints = false
        imageView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: size),
            heightAnchor.constraint(equalTo: widthAnchor),
            
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: size * 0.65),
            imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor)
        ])
    }
}
