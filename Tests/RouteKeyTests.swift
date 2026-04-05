import Testing
@testable import GitTreelineMenulet

@Suite("RouteKey")
struct RouteKeyTests {

    // Validates against the actual output of `gtl serve status` routes.
    @Test("matches CLI routes for real allocations")
    func realAllocations() {
        let cases: [(project: String, branch: String?, expected: String)] = [
            ("api-docs",            "main",                       "api-docs-main"),
            ("assessment-platform", "main",                       "assessment-platform-main"),
            ("salt",                "staging",                    "salt-staging"),
            ("website",             "main",                       "website-main"),
            ("test-app",            "main",                       "test-app-main"),
            ("wildlife_platform",   "feature/mcp-server",         "wildlife-platform-mcp-server"),
            ("wildlife_platform",   "feature/mobile-responsive",  "wildlife-platform-mobile-responsive"),
        ]
        for c in cases {
            #expect(RouteKey.make(project: c.project, branch: c.branch) == c.expected)
        }
    }

    @Test("strips branch type prefixes")
    func branchPrefixes() {
        #expect(RouteKey.make(project: "app", branch: "feature/auth")      == "app-auth")
        #expect(RouteKey.make(project: "app", branch: "chore/cleanup")     == "app-cleanup")
        #expect(RouteKey.make(project: "app", branch: "bugfix/fix-crash")  == "app-fix-crash")
        #expect(RouteKey.make(project: "app", branch: "hotfix/urgent-fix") == "app-urgent-fix")
    }

    @Test("replaces underscores with dashes")
    func underscores() {
        #expect(RouteKey.make(project: "my_app", branch: "my_branch") == "my-app-my-branch")
    }

    @Test("collapses consecutive dashes")
    func collapseDashes() {
        #expect(RouteKey.make(project: "app", branch: "foo--bar") == "app-foo-bar")
    }

    @Test("strips non-alphanumeric characters")
    func sanitize() {
        #expect(RouteKey.make(project: "My App!", branch: "feat@v2") == "myapp-featv2")
    }

    @Test("nil/empty branch returns project only")
    func noBranch() {
        #expect(RouteKey.make(project: "app", branch: nil)  == "app")
        #expect(RouteKey.make(project: "app", branch: "")   == "app")
    }

    @Test("empty project returns nil")
    func emptyProject() {
        #expect(RouteKey.make(project: "", branch: "main") == nil)
    }
}
