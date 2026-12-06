//
//  IAPOnboardingViewController.swift
//  Controllers
//
//  Created by 강동영 on 2023/10/11.
//

import UIKit
import SwiftUI
import SwiftyStoreKit

final class IAPOnboardingViewController: UIViewController {

    // MARK: - UI Properties
    private let dimmedView: UIView = {
        let view = UIView(frame: .zero)
        view.backgroundColor = .black
        view.alpha = 0
        view.translatesAutoresizingMaskIntoConstraints = false
        
        return view
    }()
    
    private let indicatorView: UIActivityIndicatorView = {
        let view = UIActivityIndicatorView()
        view.style = .large
        view.color = .white
        view.backgroundColor = .clear
        view.hidesWhenStopped = true
        view.translatesAutoresizingMaskIntoConstraints = false
        
        return view
    }()
    
    private lazy var closeButton: UIButton = {
        let button = UIButton()
        
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(tappedCloseButton), for: .touchUpInside)
        button.setImage(UIImage(systemName: "xmark"), for: .normal)
        button.imageView?.contentMode = .scaleToFill
        button.imageView?.tintColor = .label
        
        return button
    }()
    
    private let scrollView: UIScrollView = {
        let view = UIScrollView()
        view.translatesAutoresizingMaskIntoConstraints = false
        
        return view
    }()
    
    private let scrollContentsView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        
        return view
    }()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Upgrade to Pro".localized
        label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.textColor = .label
        label.font = IAPOnboardingViewController.boldFont(.title1)
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        label.setContentHuggingPriority(.required, for: .vertical)
        
        return label
    }()
    
    private let infoLabel: UILabel = {
        let label = UILabel()
        
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Pro Benefits".localized
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        label.setContentHuggingPriority(.required, for: .vertical)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        return label
    }()

    private lazy var previewHost: UIHostingController<LiveActivityPreviewCard> = {
        let host = UIHostingController(rootView: LiveActivityPreviewCard())
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        if #available(iOS 16.0, *) {
            host.sizingOptions = [.intrinsicContentSize]
        }
        return host
    }()
    
    private let priceLabel = UILabel()
    private lazy var lifetimeCard: UIStackView = {
        let title = UILabel()
        title.text = "Lifetime Pro".localized
        title.font = Self.boldFont(.title2)
        let detail = UILabel()
        detail.text = "One-Time Purchase Forever".localized
        detail.font = .preferredFont(forTextStyle: .body)
        detail.textColor = .secondaryLabel
        priceLabel.font = Self.boldFont(.title3)
        for label in [title, detail, priceLabel] {
            label.textAlignment = .center
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
            label.setContentCompressionResistancePriority(.required, for: .vertical)
            label.setContentHuggingPriority(.required, for: .vertical)
        }
        let card = UIStackView(arrangedSubviews: [title, detail, priceLabel])
        card.axis = .vertical
        card.spacing = 6
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = .init(top: 16, leading: 16, bottom: 16, trailing: 16)
        card.backgroundColor = UIColor(named: "CardBackground")
        card.layer.cornerRadius = 16
        return card
    }()

    private lazy var restoreButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("restorepurchase".localized, for: .normal)
        button.addTarget(self, action: #selector(tappedRestore), for: .touchUpInside)
        return button
    }()

    private lazy var termOfUseButton: UIButton = {
        let button = UIButton()
        
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(tappedTerms(_:)), for: .touchUpInside)
        button.setTitle("termOfUse".localized, for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.setUnderline()
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.7
        
        return button
    }()
    
    private lazy var privacyPolicyButton: UIButton = {
        let button = UIButton()
        
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(tappedTerms(_:)), for: .touchUpInside)
        button.setTitle("privacy Policy".localized, for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.setUnderline()
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.7
        
        return button
    }()
    
    /// 광고를 끝까지 보면 일정 시간 Pro 기능을 쓸 수 있다.
    private lazy var rewardedPassButton: UIButton = {
        var configuration = UIButton.Configuration.tinted()
        configuration.image = UIImage(systemName: "play.rectangle.fill")
        configuration.imagePadding = 8
        configuration.baseForegroundColor = UIColor(named: "AccentColor") ?? .label
        configuration.baseBackgroundColor = UIColor(named: "MintAccent")?.withAlphaComponent(0.22)
        configuration.cornerStyle = .medium
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14)
        
        let button = UIButton(configuration: configuration)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.accessibilityIdentifier = "paywall.rewardedPass"
        button.addTarget(self, action: #selector(tappedRewardedPassButton), for: .touchUpInside)
        
        return button
    }()
    
    /// EU·영국 등 광고 동의가 필요한 지역에서만 보인다.
    private lazy var adPrivacyButton: UIButton = {
        let button = UIButton()
        
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(tappedAdPrivacyButton), for: .touchUpInside)
        button.setTitle("Ad Privacy Settings".localized, for: .normal)
        button.setTitleColor(.secondaryLabel, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14)
        button.setUnderline()
        button.isHidden = true
        
        return button
    }()
    
    private lazy var premiumContentsView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(startPremiumButton)
        view.addSubview(rewardedPassButton)
        view.backgroundColor = UIColor(named: "AppBackground")
        return view
    }()
    
    private lazy var startPremiumButton: UIButton = {
        let button = UIButton()
        
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(tappedStartPreminumButton), for: .touchUpInside)
        button.accessibilityIdentifier = "paywall.purchase"
        button.setTitle("Buy Lifetime Pro".localized, for: .normal)
        button.titleLabel?.font = UIFont.boldSystemFont(ofSize: 20)
        button.tintColor = .label
        button.layer.cornerRadius = 10
        button.backgroundColor = UIColor(named: "MintAccent")
        button.setTitleColor(UIColor(red: 0.04, green: 0.22, blue: 0.18, alpha: 1), for: .normal)
        
        return button
    }()
    
    private static func boldFont(_ style: UIFont.TextStyle) -> UIFont {
        let base = UIFont.preferredFont(forTextStyle: style)
        let descriptor = base.fontDescriptor.withSymbolicTraits(.traitBold) ?? base.fontDescriptor
        return UIFont(descriptor: descriptor, size: 0)
    }
    
    // MARK: - Properties
    private let store = StoreKitManager.shared
    private var hasPrice = false

    @MainActor
    static func present(from viewController: UIViewController? = UIApplication.topViewController()) {
        guard let presenter = viewController, !(presenter is IAPOnboardingViewController) else { return }
        let controller = IAPOnboardingViewController()
        controller.modalPresentationStyle = .overFullScreen
        presenter.present(controller, animated: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        initLayout()
        updateRewardedPassButton()
        Task { await loadPrice() }
    }

    private func loadPrice() async {
        startPremiumButton.isEnabled = false
        let prices = await store.displayPrices()
        let price = prices[store.lifetimeProductID]
        priceLabel.text = price ?? "Price unavailable".localized
        startPremiumButton.setTitle((price == nil ? "Retry Price" : "Buy Lifetime Pro").localized, for: .normal)
        startPremiumButton.isEnabled = true
        hasPrice = price != nil
    }
}

extension IAPOnboardingViewController {
    private func initLayout() {
        view.backgroundColor = UIColor(named: "AppBackground")
        addSubViews()
        addConstraints()
    }
    
    private func addSubViews() {
        [scrollView, premiumContentsView, closeButton, dimmedView].forEach { view.addSubview($0) }
        dimmedView.addSubview(indicatorView)
        scrollView.addSubview(scrollContentsView)
    }

    private func addConstraints() {
        addChild(previewHost)
        let links = UIStackView(arrangedSubviews: [restoreButton, termOfUseButton, privacyPolicyButton, adPrivacyButton])
        links.axis = .vertical
        links.alignment = .center
        let content = UIStackView(arrangedSubviews: [titleLabel, infoLabel, previewHost.view, lifetimeCard, links])
        content.axis = .vertical
        content.spacing = 16
        content.translatesAutoresizingMaskIntoConstraints = false
        scrollContentsView.addSubview(content)
        previewHost.didMove(toParent: self)
        let safe = view.safeAreaLayoutGuide
        let preferredWidth = content.widthAnchor.constraint(equalTo: safe.widthAnchor, constant: -32)
        preferredWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: safe.topAnchor),
            closeButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            closeButton.widthAnchor.constraint(equalToConstant: 44),
            closeButton.heightAnchor.constraint(equalToConstant: 44),
            scrollView.topAnchor.constraint(equalTo: closeButton.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: premiumContentsView.topAnchor),
            scrollContentsView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            scrollContentsView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            scrollContentsView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            scrollContentsView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            scrollContentsView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            content.topAnchor.constraint(equalTo: scrollContentsView.topAnchor, constant: 8),
            content.bottomAnchor.constraint(equalTo: scrollContentsView.bottomAnchor, constant: -12),
            content.centerXAnchor.constraint(equalTo: scrollContentsView.centerXAnchor),
            content.widthAnchor.constraint(lessThanOrEqualToConstant: 560),
            content.widthAnchor.constraint(lessThanOrEqualTo: safe.widthAnchor, constant: -32),
            preferredWidth,
            premiumContentsView.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            premiumContentsView.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            premiumContentsView.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            startPremiumButton.topAnchor.constraint(equalTo: premiumContentsView.topAnchor, constant: 8),
            startPremiumButton.centerXAnchor.constraint(equalTo: premiumContentsView.centerXAnchor),
            startPremiumButton.widthAnchor.constraint(equalTo: content.widthAnchor),
            startPremiumButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 52),
            rewardedPassButton.topAnchor.constraint(equalTo: startPremiumButton.bottomAnchor, constant: 8),
            rewardedPassButton.leadingAnchor.constraint(equalTo: startPremiumButton.leadingAnchor),
            rewardedPassButton.trailingAnchor.constraint(equalTo: startPremiumButton.trailingAnchor),
            rewardedPassButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 46),
            rewardedPassButton.bottomAnchor.constraint(equalTo: premiumContentsView.bottomAnchor, constant: -6),
            dimmedView.topAnchor.constraint(equalTo: view.topAnchor),
            dimmedView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dimmedView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimmedView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            indicatorView.centerXAnchor.constraint(equalTo: dimmedView.centerXAnchor),
            indicatorView.centerYAnchor.constraint(equalTo: dimmedView.centerYAnchor)
        ])
    }

    private func donePurchases(completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: "Done".localized,
                                      message: "Purchase is completed".localized,
                                      preferredStyle: .alert)
        let okAction = UIAlertAction(title: "Ok!".localized, style: .default) { _ in
            completion?()
        }
        alert.addAction(okAction)
        
        present(alert, animated: true)
    }
    
    private func startIndicator() {
        indicatorView.startAnimating()
        indicatorView.alpha = 0.6
        dimmedView.alpha = 0.6
    }
    
    private func stopIndicator() {
        indicatorView.stopAnimating()
        indicatorView.alpha = 0
        dimmedView.alpha = 0
    }
    
    /// 이용권이 남아 있으면 만료 시각을 보여 주고 버튼을 막는다.
    private func updateRewardedPassButton() {
        if RewardedPassManager.isPassActive, let expiration = RewardedPassManager.passExpirationDate {
            rewardedPassButton.configuration?.title = "Pro Pass Active %@".localized(with: [Self.expirationText(expiration)])
            rewardedPassButton.isEnabled = false
        } else {
            rewardedPassButton.configuration?.title = "Watch Ad Pro Pass %@".localized(with: [RewardedPassManager.passDurationText])
            rewardedPassButton.isEnabled = true
        }
        adPrivacyButton.isHidden = !AdConsentManager.shared.isPrivacyOptionsRequired
    }
    
    private func showAlert(message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Ok!".localized, style: .default) { _ in completion?() })
        present(alert, animated: true)
    }
    
    /// 예: "오늘 오후 9:30", "Today at 9:30 PM"
    private static func expirationText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter.string(from: date)
    }
}

// MARK: - User Interactions
extension IAPOnboardingViewController {
    @objc
    private func tappedCloseButton() {
        self.dismiss(animated: true)
    }
    
    @objc
    private func tappedRestore() {
        startIndicator()
        Task {
            defer { stopIndicator() }
            do {
                try await store.restoreSubscription()
                if store.isSubscribed {
                    donePurchases { [weak self] in self?.dismiss(animated: true) }
                } else {
                    showAlert(message: "No purchases to restore".localized)
                }
            } catch {
                showAlert(message: error.localizedDescription)
            }
        }
    }

    @objc
    private func tappedTerms(_ button: UIButton) {
        if button == termOfUseButton {
            let urlString = "https://dy-solution.kr/terms.html"
            if let url = URL(string: urlString) {
                UIApplication.shared.open(url)
            }
        } else if button == privacyPolicyButton {
            let urlString = "https://dy-solution.kr/privacy.html#acha-charge"
            if let url = URL(string: urlString) {
                UIApplication.shared.open(url)
            }
        }
    }
    
    @objc
    private func tappedRewardedPassButton() {
        startIndicator()
        Task { @MainActor in
            let outcome = await RewardedPassManager.shared.showRewardedAd(from: self)
            stopIndicator()
            updateRewardedPassButton()
            showAlert(message: outcome.message) { [weak self] in
                // 이용권을 받았으면 구매 화면을 닫는다.
                if outcome == .rewarded {
                    self?.dismiss(animated: true)
                }
            }
        }
    }
    
    @objc
    private func tappedAdPrivacyButton() {
        Task { @MainActor in
            await AdConsentManager.shared.presentPrivacyOptions(from: self)
        }
    }
    
    @objc
    private func tappedStartPreminumButton() {
        guard hasPrice else {
            Task { await loadPrice() }
            return
        }
        startIndicator()
        SwiftyStoreKit.purchaseProduct(store.lifetimeProductID, quantity: 1, atomically: true) { result in
            Task { @MainActor in
                defer { self.stopIndicator() }
                switch result {
                case .success:
                    await self.store.refreshSubscriptionStatus()
                    // SK1 구매 직후 SK2 currentEntitlements 반영 지연으로 false가 덮어쓰이지 않도록 true를 보장한다.
                    UserDefaults.standard.set(true, forKey: StringKey.IS_SUBSCRIBED)
                    NotificationCenter.default.post(name: .proPassGranted, object: nil)
                    self.donePurchases { [weak self] in self?.dismiss(animated: true) }
                case .error(let error):
                    if error.code != .paymentCancelled { self.showAlert(message: error.localizedDescription) }
                case .deferred:
                    self.showAlert(message: "Purchase pending".localized)
                }
            }
        }
    }
}
