//
//  HomeViewController.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import UIKit
import Photos
import SwiftUI


/// Diffable identifiers are plain Strings (already Hashable + Sendable)
typealias Section = String
typealias ItemID = String

/// Non-Sendable row data we keep internally; Diffable only sees `ItemID`.
private struct ItemData {
    let id: ItemID
    let title: String
    let count: Int
    let groupRaw: String?   // "a"..."t" or nil for Others
}

@MainActor
final class HomeViewController: UIViewController, UICollectionViewDelegate {

    // UI
    private let progressView = UIProgressView(progressViewStyle: .default)
    private let progressLabel = UILabel()
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Section, ItemID>!

    // Backing store for row data (id -> data)
    private var itemsByID: [ItemID: ItemData] = [:]

    // VM
    private var viewModel: HomeViewModel!

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Groups"
        view.backgroundColor = .systemGroupedBackground
        configureNavigationBar()
        configureHeader()
        configureCollection()
        configureDataSource()
    }
    
    private func configureNavigationBar() {
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 34, weight: .bold),
            .foregroundColor: UIColor.label
        ]
        
        // Add a subtle shadow to the navigation bar
        navigationController?.navigationBar.layer.shadowColor = UIColor.black.cgColor
        navigationController?.navigationBar.layer.shadowOffset = CGSize(width: 0, height: 1)
        navigationController?.navigationBar.layer.shadowRadius = 3
        navigationController?.navigationBar.layer.shadowOpacity = 0.1
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        viewModel.start()
    }

    func configure(with vm: HomeViewModel) {
        self.viewModel = vm

        vm.onProgressChanged = { [weak self] pct, text in
            guard let self = self else { return }
            self.progressView.progress = Float(pct)
            self.progressLabel.text = text
        }

        vm.onItemsChanged = { [weak self] models in
            guard let self = self else { return }

            // Rebuild our backing store
            var newItemsByID: [ItemID: ItemData] = [:]
            let ids: [ItemID] = models.map { m in
                newItemsByID[m.id] = ItemData(id: m.id,
                                              title: m.title,
                                              count: m.count,
                                              groupRaw: m.groupRaw)
                return m.id
            }
            self.itemsByID = newItemsByID

            // Apply snapshot with String identifiers only
            var snapshot = NSDiffableDataSourceSnapshot<Section, ItemID>()
            snapshot.appendSections(["main"])
            snapshot.appendItems(ids, toSection: "main")
            self.dataSource.apply(snapshot, animatingDifferences: true)
        }
    }

    private func configureHeader() {
        // Progress label styling
        progressLabel.font = .systemFont(ofSize: 15, weight: .medium)
        progressLabel.textColor = .label
        progressLabel.text = "Scanning photos: 0% (0/0)"
        progressLabel.textAlignment = .center

        // Progress view styling
        progressView.progressTintColor = .systemBlue
        progressView.trackTintColor = .systemGray5
        progressView.layer.cornerRadius = 4
        progressView.clipsToBounds = true
        progressView.transform = CGAffineTransform(scaleX: 1.0, y: 2.0)

        // Container with modern styling
        let container = UIView()
        container.backgroundColor = .secondarySystemGroupedBackground
        container.layer.cornerRadius = 16
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOffset = CGSize(width: 0, height: 2)
        container.layer.shadowRadius = 8
        container.layer.shadowOpacity = 0.1
        container.translatesAutoresizingMaskIntoConstraints = false

        let header = UIStackView(arrangedSubviews: [progressLabel, progressView])
        header.axis = .vertical
        header.spacing = 12
        header.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(header)

        view.addSubview(container)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            container.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            container.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            
            header.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            header.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            header.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            header.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16)
        ])
    }

    private func configureCollection() {
        let layout = UICollectionViewCompositionalLayout { _, _ in
            let item = NSCollectionLayoutItem(layoutSize:
                .init(widthDimension: .fractionalWidth(1.0),
                      heightDimension: .fractionalHeight(1.0)))
            item.contentInsets = .init(top: 6, leading: 8, bottom: 6, trailing: 8)

            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: .init(widthDimension: .fractionalWidth(1.0),
                                  heightDimension: .absolute(100)),
                subitem: item,
                count: 2
            )
            
            let section = NSCollectionLayoutSection(group: group)
            section.contentInsets = .init(top: 16, leading: 16, bottom: 16, trailing: 16)
            section.interGroupSpacing = 8
            
            return section
        }

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .systemGroupedBackground
        collectionView.register(GroupCell.self, forCellWithReuseIdentifier: GroupCell.reuseID)
        collectionView.showsVerticalScrollIndicator = false
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 100),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        collectionView.delegate = self
    }

    private func configureDataSource() {
        dataSource = UICollectionViewDiffableDataSource<Section, ItemID>(
            collectionView: collectionView
        ) { [weak self] (collectionView: UICollectionView,
                         indexPath: IndexPath,
                         itemID: ItemID) -> UICollectionViewCell? in
            guard let self = self,
                  let data = self.itemsByID[itemID] else {
                return UICollectionViewCell()
            }
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: GroupCell.reuseID,
                for: indexPath
            ) as! GroupCell
            cell.configure(title: data.title, count: data.count)
            return cell
        }
    }

    // Navigation to SwiftUI detail comes next; we'll look up `itemsByID[itemID]` here.
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let itemID = dataSource.itemIdentifier(for: indexPath),
              let data = itemsByID[itemID] else { return }

        let selection = viewModel.dataForGroupRaw(data.groupRaw)
        let vm = GroupDetailViewModel(title: selection.title,
                                      assetIDs: selection.ids,
                                      library: PhotoLibraryService())
        let view = GroupDetailView(viewModel: vm)
        let host = UIHostingController(rootView: view)
        navigationController?.pushViewController(host, animated: true)
    }

}
