import UIKit

final class ChatMessageCell: UITableViewCell {
    static let reuseIdentifier = String(describing: ChatMessageCell.self)
    private static let responseAnimationStepDelay: TimeInterval = 0.13
    private static let responseAnimationTransitionDuration: TimeInterval = 0.12
    
    private let bubbleView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 16
        view.clipsToBounds = true
        return view
    }()
    
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        return label
    }()

    private let sizingLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.alpha = 0
        return label
    }()
    
    private let timeLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption2)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .right
        label.numberOfLines = 1
        return label
    }()

    private let activityIndicatorView: UIActivityIndicatorView = {
        let activityIndicatorView = UIActivityIndicatorView(style: .medium)
        activityIndicatorView.hidesWhenStopped = true
        return activityIndicatorView
    }()
    
    private var leadingConstraint: NSLayoutConstraint?
    private var trailingConstraint: NSLayoutConstraint?
    private var animationWorkItems: [DispatchWorkItem] = []
    var animatedTextDidChange: (() -> Void)?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        animationWorkItems.forEach { $0.cancel() }
        animationWorkItems.removeAll()
        messageLabel.text = nil
        sizingLabel.text = nil
        animatedTextDidChange = nil
        activityIndicatorView.stopAnimating()
    }

    func configure(with model: MessageUIModel, animated: Bool = false) {
        cancelResponseAnimation()
        sizingLabel.text = model.text
        
        if model.isOutgoing {
            bubbleView.backgroundColor = .systemBlue
            messageLabel.textColor = .white
            sizingLabel.textColor = .white
            timeLabel.textColor = UIColor.white.withAlphaComponent(0.75)
            activityIndicatorView.color = .white
            leadingConstraint?.isActive = false
            trailingConstraint?.isActive = true
        } else {
            bubbleView.backgroundColor = .secondarySystemBackground
            messageLabel.textColor = .label
            sizingLabel.textColor = .label
            timeLabel.textColor = .secondaryLabel
            activityIndicatorView.color = .secondaryLabel
            trailingConstraint?.isActive = false
            leadingConstraint?.isActive = true
        }

        if animated {
            animateResponse(text: model.text)
        } else {
            messageLabel.text = model.text
            animatedTextDidChange?()
        }

        timeLabel.text = model.timeText
        activityIndicatorView.isHidden = !model.isLoading
        model.isLoading ? activityIndicatorView.startAnimating() : activityIndicatorView.stopAnimating()
    }
    
    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        let textContainerView = UIView()
        textContainerView.translatesAutoresizingMaskIntoConstraints = false
        textContainerView.addSubview(sizingLabel)
        textContainerView.addSubview(messageLabel)
        sizingLabel.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            sizingLabel.topAnchor.constraint(equalTo: textContainerView.topAnchor),
            sizingLabel.leadingAnchor.constraint(equalTo: textContainerView.leadingAnchor),
            sizingLabel.trailingAnchor.constraint(equalTo: textContainerView.trailingAnchor),
            sizingLabel.bottomAnchor.constraint(equalTo: textContainerView.bottomAnchor),
            messageLabel.topAnchor.constraint(equalTo: textContainerView.topAnchor),
            messageLabel.leadingAnchor.constraint(equalTo: textContainerView.leadingAnchor),
            messageLabel.trailingAnchor.constraint(equalTo: textContainerView.trailingAnchor),
            //messageLabel.bottomAnchor.constraint(equalTo: textContainerView.bottomAnchor)
        ])

        let statusStackView = UIStackView(arrangedSubviews: [activityIndicatorView, textContainerView])
        statusStackView.axis = .horizontal
        statusStackView.spacing = 8
        statusStackView.alignment = .top

        let stackView = UIStackView(arrangedSubviews: [statusStackView, timeLabel])
        stackView.axis = .vertical
        stackView.spacing = 6
        stackView.alignment = .fill
        
        contentView.addSubview(bubbleView)
        bubbleView.addSubview(stackView)
        
        bubbleView.translatesAutoresizingMaskIntoConstraints = false
        stackView.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        
        leadingConstraint = bubbleView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16)
        trailingConstraint = bubbleView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)
        
        NSLayoutConstraint.activate([
            bubbleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            bubbleView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            bubbleView.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.78),
            
            stackView.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: 10),
            stackView.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 12),
            stackView.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -12),
            stackView.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -8)
        ])
    }

    private func animateResponse(text: String) {
        let normalizedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let chunks = makeResponseAnimationChunks(from: normalizedText)
        guard let firstChunk = chunks.first else {
            messageLabel.text = text
            return
        }

        messageLabel.text = firstChunk
        animatedTextDidChange?()

        for chunk in chunks.dropFirst() {
            let workItem = DispatchWorkItem { [weak self] in
                guard let self else { return }
                UIView.transition(
                    with: self.messageLabel,
                    duration: Self.responseAnimationTransitionDuration,
                    options: [.transitionCrossDissolve, .allowUserInteraction],
                    animations: {
                        self.messageLabel.text = chunk
                    },
                    completion: { [weak self] _ in
                        self?.animatedTextDidChange?()
                    }
                )
            }
            animationWorkItems.append(workItem)
            DispatchQueue.main.asyncAfter(
                deadline: .now() + Double(animationWorkItems.count) * Self.responseAnimationStepDelay,
                execute: workItem
            )
        }
    }

    private func cancelResponseAnimation() {
        animationWorkItems.forEach { $0.cancel() }
        animationWorkItems.removeAll()
    }

    private func makeResponseAnimationChunks(from text: String) -> [String] {
        guard !text.isEmpty else { return [] }
        var chunks: [String] = []
        var visibleCount = 0
        var pendingChunkLength = 0

        for character in text {
            visibleCount += 1

            if character.isWhitespace || character.isNewline {
                if pendingChunkLength > 0 {
                    pendingChunkLength += 1
                }
            } else {
                pendingChunkLength += 1
            }

            if visibleCount == 1 || pendingChunkLength >= 14 || visibleCount == text.count {
                let chunk = String(text.prefix(visibleCount))
                if chunks.last != chunk {
                    chunks.append(chunk)
                }
                pendingChunkLength = 0
            }
        }

        return chunks
    }
}
