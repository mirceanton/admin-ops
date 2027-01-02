<#-- Names the app that asked for the sign-in. Keycloak's own footer.ftl is an empty hook meant to be overridden. -->
<#macro content>
  <#if client?? && !["error", "info", "logout-confirm"]?seq_contains(pageId!"")>
    <#assign app = advancedMsg(client.name!"")>
    <#if !app?has_content><#assign app = client.clientId!""></#if>
    <#if app?has_content>
      <p class="hl-prompt">${msg("homelabContinueTo", app)}</p>
    </#if>
  </#if>
</#macro>
