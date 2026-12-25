import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-unknown-tag', () => {
    test('no-unknown-tag', { tag: '@nightly' }, async ({ page }) => {
        await expect(page).toHaveURL(/./);
    });
});
