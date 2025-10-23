//
//  GroupCell.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import UIKit

final class GroupCell: UICollectionViewCell {
    static let reuseID = "GroupCell"

    private let titleLabel = UILabel()
    private let countLabel = UILabel()
    private let iconLabel = UILabel()
    private let stack = UIStackView()
    private let containerView = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupCell()
    }
    
    private func setupCell() {
        // Container view with modern styling
        containerView.backgroundColor = .secondarySystemGroupedBackground
        containerView.layer.cornerRadius = 16
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        containerView.layer.shadowRadius = 8
        containerView.layer.shadowOpacity = 0.1
        containerView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(containerView)

        // Icon label (using SF Symbols)
        iconLabel.font = UIFont.systemFont(ofSize: 28, weight: .medium)
        iconLabel.textAlignment = .center
        iconLabel.textColor = .systemBlue

        // Title label
        titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.textColor = .label

        // Count label
        countLabel.font = .systemFont(ofSize: 13, weight: .medium)
        countLabel.textColor = .secondaryLabel
        countLabel.textAlignment = .center

        // Stack view
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false

        stack.addArrangedSubview(iconLabel)
        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(countLabel)
        containerView.addSubview(stack)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 2),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 2),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),
            
            stack.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: containerView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: containerView.trailingAnchor, constant: -8)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(title: String, count: Int) {
        titleLabel.text = title
        countLabel.text = "\(count) photo\(count == 1 ? "" : "s")"
        
        // Set appropriate icon based on group
        let iconName = iconForGroup(title)
        iconLabel.text = iconName
    }
    
    private func iconForGroup(_ groupTitle: String) -> String {
        switch groupTitle.uppercased() {
        case "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T":
            return "📷"
        case "OTHERS":
            return "📂"
        default:
            return "📸"
        }
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        containerView.transform = .identity
    }
}
