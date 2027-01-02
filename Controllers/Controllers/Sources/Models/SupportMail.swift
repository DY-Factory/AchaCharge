import Foundation

/// 설정의 문의하기. 사용자의 메일 앱에 받는 사람과 진단 정보가 채워진 초안을 연다. 앱이 직접 보내지 않는다.
enum SupportMail {
    static let address = "contact@dy-solution.kr"

    static func url(subject: String, body: String) -> URL? {
        // urlQueryAllowed는 & + = ?를 그대로 두어 기기 이름 등에 섞이면 본문이 잘린다.
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        func encode(_ text: String) -> String? {
            text.replacingOccurrences(of: "\n", with: "\r\n").addingPercentEncoding(withAllowedCharacters: allowed)
        }
        guard let subject = encode(subject), let body = encode(body) else { return nil }
        return URL(string: "mailto:\(address)?subject=\(subject)&body=\(body)")
    }
}
