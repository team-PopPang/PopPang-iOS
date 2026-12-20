public final class PopupUsecaseImpl: PopupUsecaseProtocol {
    private let popupRepository: PopupRepositoryProtocol

    public init(popupRepository: PopupRepositoryProtocol) {
        self.popupRepository = popupRepository
    }

    public func getFavoriteList() async throws -> [Popup] {
        try await popupRepository.getFavoriteList()
    }

    public func getPersonalFilteredPopupList(
        userUuid: String,
        region: String,
        district: String,
        homeSortStandard: String
    ) async throws -> [Popup] {
        try await popupRepository.getPersonalFilteredPopupList(
            userUuid: userUuid,
            region: region,
            district: district,
            homeSortStandard: homeSortStandard
        )
    }

    public func getFilteredPopupList(region: String, district: String, homeSortStandard: String) async throws -> [Popup] {
        try await popupRepository.getFilteredPopupList(region: region, district: district, homeSortStandard: homeSortStandard)
    }

    public func getUserRandomPopupList() async throws -> [Popup] {
        try await popupRepository.getUserRandomPopupList()
    }

    public func getUserUpcomingPopupList() async throws -> [Popup] {
        try await popupRepository.getUserUpcomingPopupList()
    }

    public func getMapPopupList(
        region: String,
        district: String,
        latitude: Double?,
        longitude: Double?,
        mapSortStandard: String,
        recommendIds: [Int],
        keyword: String?
    ) async throws -> [Popup] {
        try await popupRepository.getMapPopupList(
            region: region,
            district: district,
            latitude: latitude,
            longitude: longitude,
            mapSortStandard: mapSortStandard,
            recommendIds: recommendIds,
            keyword: keyword
        )
    }

    public func getMapCategoryList() async throws -> [MapCategory] {
        try await popupRepository.getMapCategoryList()
    }

    public func getPersonalSearchPopupList(searchText: String) async throws -> [Popup] {
        try await popupRepository.getPersonalSearchPopupList(searchText: searchText)
    }

    public func getPersonalMapFilteredPopupList(
        userUuid: String,
        region: String,
        district: String,
        latitude: Double?,
        longitude: Double?,
        mapSortStandard: String
    ) async throws -> [Popup] {
        try await popupRepository.getPersonalMapFilteredPopupList(
            userUuid: userUuid,
            region: region,
            district: district,
            latitude: latitude,
            longitude: longitude,
            mapSortStandard: mapSortStandard
        )
    }

    public func getRelatedPopupList(popupUuid: String) async throws -> [Popup] {
        try await popupRepository.getRelatedPopupList(popupUuid: popupUuid)
    }

    public func getNearbyPopupList(popupUuid: String) async throws -> [Popup] {
        try await popupRepository.getNearbyPopupList(popupUuid: popupUuid)
    }

    public func getAlertPopupList() async throws -> [Popup] {
        try await popupRepository.getAlertPopupList()
    }

    public func removeAlertPopup(popupUuid: String) async throws {
        try await popupRepository.removeAlertPopup(popupUuid: popupUuid)
    }

    public func getPopupDetail(popupUuid: String) async throws -> PopupDetail {
        try await popupRepository.getPopupDetail(popupUuid: popupUuid)
    }

    public func increaseViewCount(popupUuid: String) async throws {
        try await popupRepository.increaseViewCount(popupUuid: popupUuid)
    }

    public func addFavorite(userUuid: String, popupUuid: String) async throws {
        try await popupRepository.addFavorite(userUuid: userUuid, popupUuid: popupUuid)
    }

    public func removeFavorite(userUuid: String, popupUuid: String) async throws {
        try await popupRepository.removeFavorite(userUuid: userUuid, popupUuid: popupUuid)
    }

    public func addFavorite(popupUuid: String) async throws {
        try await popupRepository.addFavorite(popupUuid: popupUuid)
    }

    public func removeFavorite(popupUuid: String) async throws {
        try await popupRepository.removeFavorite(popupUuid: popupUuid)
    }

    public func getRegionList() async throws -> [RegionList] {
        try await popupRepository.getRegionList()
    }

    public func getPopularRecommendList() async throws -> [Recommend] {
        try await popupRepository.getPopularRecommendList()
    }

    public func getPopularRecommendPopupList(userUuid: String, recommendId: Int) async throws -> [Popup] {
        try await popupRepository.getPopularRecommendPopupList(
            userUuid: userUuid,
            recommendId: recommendId
        )
    }
}
