<?php
/* Smarty version 3.1.29, created on 2018-12-23 11:16:22
  from "/home/mhd-01/www.enricod.it/htdocs/templates/about.tpl" */

if ($_smarty_tpl->smarty->ext->_validateCompiled->decodeProperties($_smarty_tpl, array (
  'has_nocache_code' => false,
  'version' => '3.1.29',
  'unifunc' => 'content_5c1f6076d8d6b8_80470512',
  'file_dependency' => 
  array (
    '319c22621302ecab86b40fe91488f77316adbd94' => 
    array (
      0 => '/home/mhd-01/www.enricod.it/htdocs/templates/about.tpl',
      1 => 1545560170,
      2 => 'file',
    ),
  ),
  'includes' => 
  array (
    'file:header.tpl' => 1,
    'file:footer.tpl' => 1,
  ),
),false)) {
function content_5c1f6076d8d6b8_80470512 ($_smarty_tpl) {
$_smarty_tpl->smarty->ext->configLoad->_loadConfigFile($_smarty_tpl, "test.conf", "setup", 0);
?>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:header.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array('title'=>"Enrico Donelli Photography",'page'=>"about"), 0, false);
?>


<div class="container">
    <!-- Full Page Image Background Carousel Header -->
    <header >
        <h1>About me</h1>

    </header>

        <div>
            <p>Enrico Donelli</p>
            <p>I live in Brescia, Italy.</p>
            <p>Father of three girls, passionate photographer.</p>

            <div>
                <a href="http://www.instagram.com/edonelli" target="_new"><img title="follow me on instagram" src="img/instagram_icon.jpg" width="120px" /></a>
                <a href="https://www.flickr.com/photos/enricod/" target="_new"><img title="follow me on flickr" src="img/flickr.png" width="80px" /></a>
            </div>
        </div>


</div>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:footer.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array(), 0, false);
?>

<?php }
}
